import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/food_listing.dart';
import '../models/food_listing_model.dart';

abstract class ListingsRemoteDataSource {
  Future<List<FoodListingModel>> getNearbyListings({
    required double latitude,
    required double longitude,
    required double radiusKm,
    FoodCondition? condition,
    FoodCategory? category,
  });

  Future<FoodListingModel> getListingById(String id);

  Future<FoodListingModel> createListing(FoodListingModel listing);

  Future<FoodListingModel> updateListingStatus(
    String id,
    ListingStatus newStatus,
  );

  Future<void> cancelListing(String id, String ownerId);

  /// Stream realtime các đơn status=available, chưa hết hạn.
  /// Lọc theo bán kính client-side bằng Haversine.
  Stream<List<FoodListingModel>> watchNearbyListings({
    required double latitude,
    required double longitude,
    required double radiusKm,
  });

  /// Nhận đơn an toàn qua Firestore runTransaction.
  /// Trả về true nếu thành công, false nếu đã có người nhận trước.
  Future<bool> claimListing(String id, String receiverId);
}

/// Firestore implementation for Listings (food_listings collection).
///
/// NOTE: Geo-radius filtering is done client-side for now (Haversine).
/// For production scale, replace with GeoFlutterFire or a Cloud Function
/// that queries a geohash index.
class ListingsFirebaseDataSourceImpl implements ListingsRemoteDataSource {
  final FirebaseFirestore _firestore;

  ListingsFirebaseDataSourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('food_listings');

  @override
  Future<List<FoodListingModel>> getNearbyListings({
    required double latitude,
    required double longitude,
    required double radiusKm,
    FoodCondition? condition,
    FoodCategory? category,
  }) async {
    // Lọc trạng thái trên Firestore trước khi lọc khoảng cách ở client.
    // Không giới hạn theo số bài mới nhất: như vậy có thể bỏ sót đơn ở gần.
    final snapshot = await _col
        .where('status', isEqualTo: ListingStatus.available.name)
        .get();

    var listings = snapshot.docs
        .map((doc) => FoodListingModel.fromMap(doc.data(), doc.id))
        .where((listing) =>
            listing.status == ListingStatus.available &&
            listing.expiresAt.isAfter(DateTime.now()))
        .toList();
    listings.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (condition != null) {
      listings = listings.where((l) => l.condition == condition).toList();
    }
    if (category != null) {
      listings = listings.where((l) => l.category == category).toList();
    }

    // Lọc theo khoảng cách nếu có tọa độ hợp lệ
    if (latitude != 0 && longitude != 0 && radiusKm > 0) {
      final nearby = listings.where((listing) {
        final dist = _haversineKm(
          latitude,
          longitude,
          listing.latitude,
          listing.longitude,
        );
        return dist <= radiusKm;
      }).toList();

      return nearby;
    }

    // Không có tọa độ hợp lệ thì chỉ trả dữ liệu thô; FoodMap luôn có
    // fallback về trung tâm Đà Nẵng nên vẫn lọc đúng bán kính 20 km.
    return listings;
  }

  @override
  Future<FoodListingModel> getListingById(String id) async {
    final snapshot = await _col.doc(id).get();
    if (!snapshot.exists) throw Exception('Listing $id not found');
    return FoodListingModel.fromMap(snapshot.data()!, snapshot.id);
  }

  @override
  Future<FoodListingModel> createListing(FoodListingModel listing) async {
    final docRef = listing.id.isEmpty ? _col.doc() : _col.doc(listing.id);
    final data = listing.toMap();
    await docRef.set(data);

    final saved = FoodListingModel.fromMap(
      {...data, 'id': docRef.id},
      docRef.id,
    );
    return saved;
  }

  @override
  Future<FoodListingModel> updateListingStatus(
    String id,
    ListingStatus newStatus,
  ) async {
    await _col.doc(id).update({'status': newStatus.name});
    final snapshot = await _col.doc(id).get();
    return FoodListingModel.fromMap(snapshot.data()!, snapshot.id);
  }

  @override
  Future<void> cancelListing(String id, String ownerId) async {
    // Verify ownership before cancelling
    final snapshot = await _col.doc(id).get();
    if (!snapshot.exists) throw Exception('Listing not found');

    final data = snapshot.data()!;
    if (data['ownerId'] != ownerId) {
      throw Exception('Unauthorized: only the owner can cancel this listing');
    }

    await _col.doc(id).update({'status': ListingStatus.cancelled.name});
  }

  @override
  Stream<List<FoodListingModel>> watchNearbyListings({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) {
    // Lấy tất cả đơn còn available để không bỏ sót đơn gần nhưng đăng cũ.
    // Firestore chưa có geohash nên expiresAt và khoảng cách vẫn lọc client-side.
    return _col
        .where('status', isEqualTo: ListingStatus.available.name)
        .snapshots()
        .map((snapshot) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final all = snapshot.docs
          .map((doc) => FoodListingModel.fromMap(doc.data(), doc.id))
          .where((listing) =>
              listing.status == ListingStatus.available &&
              listing.expiresAt.millisecondsSinceEpoch > nowMs)
          .toList();
      all.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Lọc theo khoảng cách nếu có toạ độ hợp lệ
      if (latitude != 0 && longitude != 0 && radiusKm > 0) {
        final nearby = all.where((listing) {
          final dist = _haversineKm(
            latitude,
            longitude,
            listing.latitude,
            listing.longitude,
          );
          return dist <= radiusKm;
        }).toList();

        return nearby;
      }

      // Không có tọa độ hợp lệ thì trả dữ liệu thô.
      return all;
    });
  }

  @override
  Future<bool> claimListing(String id, String receiverId) async {
    final docRef = _col.doc(id);
    bool claimed = false;

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) {
        throw Exception('Đơn không tồn tại.');
      }
      final status = snapshot.data()?['status'] as String?;
      final data = snapshot.data()!;
      final expiresAt = FoodListingModel.fromMap(data, snapshot.id).expiresAt;
      if (status != ListingStatus.available.name ||
          !expiresAt.isAfter(DateTime.now()) ||
          data['ownerId'] == receiverId) {
        claimed = false;
        return;
      }
      transaction.update(docRef, {
        'status': ListingStatus.reserved.name,
        'receiverId': receiverId,
        'claimedAt': DateTime.now().millisecondsSinceEpoch,
      });
      claimed = true;
    });

    return claimed;
  }

  /// Haversine formula — trả về khoảng cách km giữa hai toạ độ.
  double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371.0; // Earth radius in km
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.asin(math.sqrt(a));
    return r * c;
  }

  double _toRad(double deg) => deg * math.pi / 180;
}
