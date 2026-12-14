import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../map_search/presentation/providers/location_provider.dart';
import '../../data/datasources/listings_remote_data_source.dart';
import '../../data/models/food_listing_model.dart';
import '../../data/repositories/listings_repository_impl.dart';
import '../../domain/entities/food_listing.dart';
import '../../domain/repositories/listings_repository.dart';
import '../../domain/usecases/create_listing_usecase.dart';
import '../../domain/usecases/get_listings_usecase.dart';

// ── Infrastructure providers ────────────────────────────────────────────────

final listingsRemoteDataSourceProvider = Provider<ListingsRemoteDataSource>((
  ref,
) {
  return ListingsFirebaseDataSourceImpl();
});

final listingsRepositoryProvider = Provider<ListingsRepository>((ref) {
  return ListingsRepositoryImpl(
    remoteDataSource: ref.watch(listingsRemoteDataSourceProvider),
    networkInfo: NetworkInfoImpl(),
  );
});

// ── UseCase providers ────────────────────────────────────────────────────────

final getListingsUseCaseProvider = Provider<GetListingsUseCase>((ref) {
  return GetListingsUseCase(ref.watch(listingsRepositoryProvider));
});

final getListingDetailUseCaseProvider = Provider<GetListingDetailUseCase>((
  ref,
) {
  return GetListingDetailUseCase(ref.watch(listingsRepositoryProvider));
});

final createListingUseCaseProvider = Provider<CreateListingUseCase>((ref) {
  return CreateListingUseCase(ref.watch(listingsRepositoryProvider));
});

final cancelListingUseCaseProvider = Provider<CancelListingUseCase>((ref) {
  return CancelListingUseCase(ref.watch(listingsRepositoryProvider));
});

// ── Nearby listings (one-shot FutureProvider) ───────────────────────────────

/// FutureProvider one-shot (dùng cho màn hình detail và các nơi không cần realtime).
/// Mặc định truy vấn thực phẩm gần trung tâm Đà Nẵng, không kích hoạt GPS nền.
final nearbyListingsProvider = FutureProvider.autoDispose<List<FoodListing>>(
  (ref) async {
    final locationState = ref.watch(locationProvider);
    final useCase = ref.watch(getListingsUseCaseProvider);
    final result = await useCase(
      latitude: locationState.position?.latitude ?? 16.0544,
      longitude: locationState.position?.longitude ?? 108.2022,
      radiusKm: AppConstants.maxSearchRadiusKm,
    );
    return result.fold(
      (failure) => throw Exception(failure.message),
      (listings) => listings,
    );
  },
);

// ── Single listing detail ────────────────────────────────────────────────────

final listingDetailProvider =
    FutureProvider.family.autoDispose<FoodListing, String>((ref, id) async {
  final useCase = ref.watch(getListingDetailUseCaseProvider);
  final result = await useCase(id);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (listing) => listing,
  );
});

/// Tin đang giữ chỗ của một người, cập nhật realtime để cả hai bên mở QR.
final ownedReservedListingsProvider =
    StreamProvider.family.autoDispose<List<FoodListing>, String>((ref, userId) {
  final listings = FirebaseFirestore.instance.collection('food_listings');
  return listings.where('ownerId', isEqualTo: userId).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => FoodListingModel.fromMap(doc.data(), doc.id))
          .where((listing) =>
              listing.status == ListingStatus.reserved &&
              listing.reservationId != null)
          .toList());
});

final receivedReservedListingsProvider =
    StreamProvider.family.autoDispose<List<FoodListing>, String>((ref, userId) {
  final listings = FirebaseFirestore.instance.collection('food_listings');
  return listings.where('receiverId', isEqualTo: userId).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => FoodListingModel.fromMap(doc.data(), doc.id))
          .where((listing) =>
              listing.status == ListingStatus.reserved &&
              listing.reservationId != null)
          .toList());
});

// ── Claim listing (Firestore transaction) ────────────────────────────────────

/// Typedef hàm nhận đơn để inject vào widget.
typedef ClaimListingFn = Future<Either<Failure, bool>> Function(
  String id,
  String receiverId,
);

/// Provider trả về hàm claimListing từ repository.
/// Dùng trong ListingBottomSheet: ref.read(claimListingProvider)(id, userId).
final claimListingProvider = Provider<ClaimListingFn>((ref) {
  final repo = ref.watch(listingsRepositoryProvider);
  return (String id, String receiverId) => repo.claimListing(id, receiverId);
});
