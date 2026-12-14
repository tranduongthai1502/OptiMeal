import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../auth/domain/entities/user_entity.dart';
import '../../domain/entities/food_listing.dart';

class FoodListingModel extends FoodListing {
  const FoodListingModel({
    required super.id,
    required super.title,
    required super.description,
    required super.photos,
    super.locationPhotos = const [],
    required super.quantity,
    super.unit = 'phần',
    super.category = FoodCategory.cookedMeals,
    required super.condition,
    super.price,
    required super.expiresAt,
    required super.pickupWindowStart,
    required super.pickupWindowEnd,
    required super.latitude,
    required super.longitude,
    required super.addressText,
    required super.allergenTags,
    required super.ownerId,
    required super.ownerName,
    required super.ownerType,
    required super.status,
    super.reservationId,
    super.receiverId,
    super.isCharityPoint = false,
    required super.createdAt,
  });

  factory FoodListingModel.fromEntity(FoodListing entity) {
    return FoodListingModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      photos: entity.photos,
      locationPhotos: entity.locationPhotos,
      quantity: entity.quantity,
      unit: entity.unit,
      category: entity.category,
      condition: entity.condition,
      price: entity.price,
      expiresAt: entity.expiresAt,
      pickupWindowStart: entity.pickupWindowStart,
      pickupWindowEnd: entity.pickupWindowEnd,
      latitude: entity.latitude,
      longitude: entity.longitude,
      addressText: entity.addressText,
      allergenTags: entity.allergenTags,
      ownerId: entity.ownerId,
      ownerName: entity.ownerName,
      ownerType: entity.ownerType,
      status: entity.status,
      reservationId: entity.reservationId,
      receiverId: entity.receiverId,
      isCharityPoint: entity.isCharityPoint,
      createdAt: entity.createdAt,
    );
  }

  factory FoodListingModel.fromMap(Map<String, dynamic> map, String id) {
    return FoodListingModel(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      photos: (map['photos'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      locationPhotos: (map['locationPhotos'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      unit: map['unit'] as String? ?? 'phần',
      category: FoodCategory.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => FoodCategory.cookedMeals,
      ),
      condition:
          map['condition'] == 'paid' ? FoodCondition.paid : FoodCondition.free,
      price: (map['price'] as num?)?.toDouble(),
      expiresAt: _parseDateTime(
        map['expiresAt'],
        DateTime.now().add(const Duration(hours: 4)),
      ),
      pickupWindowStart:
          _parseDateTime(map['pickupWindowStart'], DateTime.now()),
      pickupWindowEnd: _parseDateTime(
        map['pickupWindowEnd'],
        DateTime.now().add(const Duration(hours: 2)),
      ),
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      addressText: map['addressText'] as String? ?? '',
      allergenTags: (map['allergenTags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? 'Người dùng',
      ownerType: UserRole.values.firstWhere(
        (r) => r.name == map['ownerType'],
        orElse: () => UserRole.individual,
      ),
      status: ListingStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => ListingStatus.available,
      ),
      reservationId: map['reservationId'] as String?,
      receiverId: map['receiverId'] as String?,
      isCharityPoint: map['isCharityPoint'] as bool? ?? false,
      createdAt: _parseDateTime(map['createdAt'], DateTime.now()),
    );
  }

  /// Firebase cũ có thể lưu ngày dưới dạng milliseconds, Timestamp hoặc chuỗi.
  /// Chuẩn hoá tất cả về DateTime để một bản ghi lỗi không làm hỏng cả stream.
  static DateTime _parseDateTime(dynamic value, DateTime fallback) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? fallback;
    }
    return fallback;
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'photos': photos,
      'locationPhotos': locationPhotos,
      'quantity': quantity,
      'unit': unit,
      'category': category.name,
      'condition': condition.name,
      'price': price,
      'expiresAt': expiresAt.millisecondsSinceEpoch,
      'pickupWindowStart': pickupWindowStart.millisecondsSinceEpoch,
      'pickupWindowEnd': pickupWindowEnd.millisecondsSinceEpoch,
      'latitude': latitude,
      'longitude': longitude,
      'addressText': addressText,
      'allergenTags': allergenTags,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'ownerType': ownerType.name,
      'status': status.name,
      if (reservationId != null) 'reservationId': reservationId,
      if (receiverId != null) 'receiverId': receiverId,
      'isCharityPoint': isCharityPoint,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }
}
