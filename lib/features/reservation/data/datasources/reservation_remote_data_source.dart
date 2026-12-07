import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/reservation.dart';
import '../models/reservation_model.dart';

abstract class ReservationRemoteDataSource {
  Future<ReservationModel> createHoldReservation({
    required String listingId,
    required String claimerId,
    required String ownerId,
  });

  Future<ReservationModel> getReservationById(String id);

  Future<ReservationModel> confirmPickup({
    required String reservationId,
    required String qrCodeData,
  });

  Future<void> cancelReservation(String reservationId);

  Future<ReservationModel> markAsExpired(String reservationId);
}

/// Firestore implementation for Reservation data source.
/// Collection: `reservations`
class ReservationFirebaseDataSourceImpl implements ReservationRemoteDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ReservationFirebaseDataSourceImpl(
      {FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('reservations');
  CollectionReference<Map<String, dynamic>> get _listings =>
      _firestore.collection('food_listings');

  @override
  Future<ReservationModel> createHoldReservation({
    required String listingId,
    required String claimerId,
    required String ownerId,
  }) async {
    final docRef = _col.doc(); // auto-generated ID
    final id = docRef.id;
    final now = DateTime.now();

    final model = ReservationModel(
      id: id,
      listingId: listingId,
      claimerId: claimerId,
      ownerId: ownerId,
      status: ReservationStatus.held,
      heldAt: now,
      expiresAt: now.add(const Duration(minutes: 20)),
      qrCodeData: 'OPTIMEAL-PICKUP-$id-$claimerId',
    );

    final listingRef = _listings.doc(listingId);
    await _firestore.runTransaction((transaction) async {
      final listing = await transaction.get(listingRef);
      if (!listing.exists) throw Exception('Đơn không tồn tại.');
      final data = listing.data()!;
      if (data['ownerId'] != ownerId || claimerId == ownerId) {
        throw Exception('Bạn không thể giữ chỗ đơn này.');
      }
      if (data['status'] != 'available' ||
          _expiryMillis(data['expiresAt']) <=
              DateTime.now().millisecondsSinceEpoch) {
        throw Exception('Đơn đã được nhận hoặc hết hạn.');
      }
      transaction.set(docRef, model.toMap());
      transaction.update(listingRef, {
        'status': 'reserved',
        'receiverId': claimerId,
        'claimedAt': now.millisecondsSinceEpoch,
        'reservationId': id,
      });
    });
    return model;
  }

  @override
  Future<ReservationModel> getReservationById(String id) async {
    final snapshot = await _col.doc(id).get();
    if (!snapshot.exists) {
      throw Exception('Reservation $id not found');
    }
    final reservation = ReservationModel.fromMap(snapshot.data()!, snapshot.id);
    if (reservation.status == ReservationStatus.held &&
        !reservation.expiresAt.isAfter(DateTime.now())) {
      return markAsExpired(id);
    }
    return reservation;
  }

  @override
  Future<ReservationModel> confirmPickup({
    required String reservationId,
    required String qrCodeData,
  }) async {
    final docRef = _col.doc(reservationId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) throw Exception('Lượt giữ chỗ không tồn tại.');
      final current = ReservationModel.fromMap(snapshot.data()!, snapshot.id);
      final listingRef = _listings.doc(current.listingId);
      final listing = await transaction.get(listingRef);
      if (_auth.currentUser?.uid != current.ownerId ||
          qrCodeData != current.qrCodeData ||
          current.status != ReservationStatus.held ||
          !current.expiresAt.isAfter(DateTime.now()) ||
          !listing.exists ||
          listing.data()?['reservationId'] != reservationId ||
          listing.data()?['status'] != 'reserved') {
        throw Exception('Mã QR không hợp lệ hoặc lượt giữ chỗ đã hết hạn.');
      }
      transaction.update(docRef, {
        'donorConfirmed': true,
        'status': ReservationStatus.completed.name,
        'completedAt': DateTime.now().millisecondsSinceEpoch,
      });
      transaction.update(listingRef, {'status': 'completed'});
    });
    final updated = await docRef.get();
    return ReservationModel.fromMap(updated.data()!, updated.id);
  }

  @override
  Future<void> cancelReservation(String reservationId) async {
    await _finishHold(reservationId, ReservationStatus.cancelled);
  }

  Future<void> _finishHold(
      String reservationId, ReservationStatus status) async {
    final reservationRef = _col.doc(reservationId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reservationRef);
      if (!snapshot.exists) throw Exception('Lượt giữ chỗ không tồn tại.');
      final current = ReservationModel.fromMap(snapshot.data()!, snapshot.id);
      if (current.status != ReservationStatus.held) return;
      if (status == ReservationStatus.cancelled &&
          _auth.currentUser?.uid != current.claimerId &&
          _auth.currentUser?.uid != current.ownerId) {
        throw Exception('Bạn không có quyền hủy lượt giữ chỗ.');
      }
      if (status == ReservationStatus.expired &&
          current.expiresAt.isAfter(DateTime.now())) {
        return;
      }
      final listingRef = _listings.doc(current.listingId);
      final listing = await transaction.get(listingRef);
      transaction.update(reservationRef, {'status': status.name});
      if (listing.exists &&
          listing.data()?['status'] == 'reserved' &&
          listing.data()?['reservationId'] == reservationId) {
        transaction.update(listingRef, {
          'status': _expiryMillis(listing.data()?['expiresAt']) >
                  DateTime.now().millisecondsSinceEpoch
              ? 'available'
              : 'expired',
          'receiverId': FieldValue.delete(),
          'claimedAt': FieldValue.delete(),
          'reservationId': FieldValue.delete(),
        });
      }
    });
  }

  @override
  Future<ReservationModel> markAsExpired(String reservationId) async {
    await _finishHold(reservationId, ReservationStatus.expired);
    final snapshot = await _col.doc(reservationId).get();
    return ReservationModel.fromMap(snapshot.data()!, snapshot.id);
  }

  int _expiryMillis(dynamic value) => value is Timestamp
      ? value.millisecondsSinceEpoch
      : (value as num?)?.toInt() ?? 0;
}
