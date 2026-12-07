import 'dart:async';

import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/presentation/widgets/home_dashboard_app_bar.dart';
import '../../../listings/domain/entities/food_listing.dart';
import '../providers/location_provider.dart';
import '../providers/map_search_provider.dart';
import '../providers/routing_provider.dart';
import '../widgets/listing_bottom_sheet.dart';
import '../widgets/map_controls.dart';
import '../widgets/map_pin_widgets.dart';

/// Toạ độ trung tâm mặc định: Đà Nẵng.
const _kDefaultCenter = LatLng(16.0544, 108.2022);

/// Màn hình bản đồ chính — hiển thị marker món ăn, vị trí người dùng,
/// bán kính tìm kiếm, và tuyến đường OSRM.
class HomeMapSearchScreen extends ConsumerStatefulWidget {
  const HomeMapSearchScreen({super.key});

  @override
  ConsumerState<HomeMapSearchScreen> createState() =>
      _HomeMapSearchScreenState();
}

class _HomeMapSearchScreenState extends ConsumerState<HomeMapSearchScreen>
    with TickerProviderStateMixin {
  final _mapController = MapController();
  final _searchController = TextEditingController();

  /// AnimationController cho UserLocationBeacon và marker đang sắp hết hạn.
  late final AnimationController _beaconController;
  Timer? _expiryRefreshTimer;

  String _searchQuery = '';

  /// Đảm bảo chỉ auto-pan về vị trí người dùng một lần khi GPS lần đầu có kết quả.
  bool _hasCenteredOnUser = false;
  bool _hasCenteredOnGps = false;
  RouteParams? _lastFittedRoute;

  @override
  void initState() {
    super.initState();
    _beaconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _expiryRefreshTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _expiryRefreshTimer?.cancel();
    _mapController.dispose();
    _searchController.dispose();
    _beaconController.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  void _moveToUser(LatLng pos) {
    _mapController.move(pos, 15.5);
  }

  /// Fit camera để thấy trọn tuyến đường.
  void _fitRouteBounds(List<LatLng> points) {
    if (points.isEmpty) return;
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.all(52),
      ),
    );
  }

  void _clearRoute() {
    _lastFittedRoute = null;
    ref.read(activeRouteProvider.notifier).state = null;
  }

  void _openListingSheet(FoodListing listing) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListingBottomSheet(listing: listing),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final user = ref.watch(authStateProvider).user;
    final locationState = ref.watch(locationProvider);
    final listingsAsync = ref.watch(nearbyListingsStreamProvider);
    final routeParams = ref.watch(activeRouteProvider);

    final userText = user != null
        ? (user.displayName != null && user.displayName!.isNotEmpty
            ? user.displayName!
            : (user.phoneNumber.isNotEmpty
                ? user.phoneNumber
                : (isEnglish ? 'Signed in' : 'Đã đăng nhập')))
        : (isEnglish ? 'Not signed in' : 'Chưa đăng nhập');
    final locationLabel = locationState.hasPosition
        ? (locationState.isPrecise
            ? (isEnglish ? '$userText (GPS on)' : '$userText (Đã bật GPS)')
            : (isEnglish
                ? '$userText (approximate location)'
                : '$userText (Vị trí ước lượng)'))
        : userText;

    // Auto-pan lần đầu khi GPS có kết quả
    if (locationState.hasPosition &&
        (!_hasCenteredOnUser ||
            (locationState.isPrecise && !_hasCenteredOnGps))) {
      _hasCenteredOnUser = true;
      if (locationState.isPrecise) _hasCenteredOnGps = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _moveToUser(LatLng(
          locationState.position!.latitude,
          locationState.position!.longitude,
        ));
      });
    }

    final userLatLng = locationState.hasPosition
        ? LatLng(
            locationState.position!.latitude,
            locationState.position!.longitude,
          )
        : null;

    // Lọc theo từ khoá tìm kiếm
    final allListings = (listingsAsync.valueOrNull ?? const <FoodListing>[])
        .where((listing) => listing.isStillValid)
        .toList();
    final query = _searchQuery.trim().toLowerCase();
    final visibleListings = query.isEmpty
        ? allListings
        : allListings
            .where(
              (l) =>
                  l.title.toLowerCase().contains(query) ||
                  l.description.toLowerCase().contains(query),
            )
            .toList();

    return Scaffold(
      backgroundColor: AppColors.bgSurface,
      body: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 104),
              Expanded(
                child: Stack(
                  children: [
                    // ── Bản đồ ────────────────────────────────────────────────
                    Positioned.fill(
                      child: _buildMap(
                        visibleListings: visibleListings,
                        userLatLng: userLatLng,
                        routeParams: routeParams,
                      ),
                    ),

                    // ── Thanh tìm kiếm ────────────────────────────────────────
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: MapSearchBar(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                      ),
                    ),

                    // ── Cảnh báo GPS (nếu có) ─────────────────────────────────
                    if (locationState.errorMessage != null)
                      Positioned(
                        top: 72,
                        left: 16,
                        right: 16,
                        child: _GpsWarningBanner(
                          message: locationState.errorMessage!,
                        ),
                      ),

                    // ── Chip tuyến đường ──────────────────────────────────────
                    if (routeParams != null)
                      Positioned(
                        top: locationState.errorMessage != null ? 120 : 72,
                        left: 16,
                        right: 68,
                        child: _RouteInfoChip(
                          params: routeParams,
                          onClose: _clearRoute,
                          onFit: (points) {
                            if (!mounted || _lastFittedRoute == routeParams) {
                              return;
                            }
                            _lastFittedRoute = routeParams;
                            _fitRouteBounds(points);
                          },
                        ),
                      ),

                    // ── Nút vị trí + zoom ─────────────────────────────────────
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MapFloatingButton(
                            icon: Icons.my_location_rounded,
                            iconColor: userLatLng != null
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                            onTap: () {
                              if (userLatLng != null) {
                                _moveToUser(userLatLng);
                              } else {
                                ref.read(locationProvider.notifier).refresh();
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          MapFloatingButton(
                            icon: Icons.add,
                            iconColor: AppColors.onSurface,
                            onTap: () => _mapController.move(
                              _mapController.camera.center,
                              _mapController.camera.zoom + 1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          MapFloatingButton(
                            icon: Icons.remove,
                            iconColor: AppColors.onSurface,
                            onTap: () => _mapController.move(
                              _mapController.camera.center,
                              _mapController.camera.zoom - 1,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Đếm kết quả ───────────────────────────────────────────
                    Positioned(
                      left: 16,
                      right: 76,
                      bottom: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLowest,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0F000000),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: listingsAsync.when(
                          loading: () => const AppText(
                            'Đang tải đơn thực phẩm...',
                            style: TextStyle(fontSize: 12),
                          ),
                          error: (_, __) => const AppText(
                            'Không tải được dữ liệu. Kiểm tra mạng.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.error,
                            ),
                          ),
                          data: (_) => AppText(
                            visibleListings.isEmpty
                                ? 'Không có mẻ thực phẩm trong bán kính ${ref.watch(searchFilterProvider).radiusKm.toStringAsFixed(0)} km.'
                                : 'Có ${visibleListings.length} mẻ thực phẩm trong bán kính ${ref.watch(searchFilterProvider).radiusKm.toStringAsFixed(0)} km.',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 64),
            ],
          ),

          // ── App bar ──────────────────────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: HomeDashboardAppBar(
              locationLabel: locationLabel,
              onProfileTap: () => context.push(RoutePaths.profile),
              onSettingsTap: () => context.push(RoutePaths.settings),
              onHelpTap: () => showAboutDialog(
                context: context,
                applicationName: AppConstants.appName,
                applicationVersion: '1.0.0',
                children: [
                  AppText(
                    Localizations.localeOf(context).languageCode == 'en'
                        ? 'OptiMeal connects the community to share and receive food that is still safe to eat, helping reduce food waste.'
                        : 'OptiMeal kết nối cộng đồng để chia sẻ và nhận thực phẩm còn sử dụng được, góp phần giảm lãng phí thực phẩm.',
                  ),
                ],
              ),
              onLogoutTap: () async {
                await ref.read(authStateProvider.notifier).signOut();
                if (context.mounted) context.go(RoutePaths.login);
              },
              displayName: user?.displayName,
              email: user?.email,
              phoneNumber: user?.phoneNumber,
              avatarUrl: user?.avatarUrl,
            ),
          ),

          // ── Bottom nav bar ───────────────────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: AppBottomNavBar(
              centerIndex: 2,
              items: [
                AppBottomNavItem(
                  icon: Icons.eco_rounded,
                  label: 'Home',
                  onTap: () => context.go(RoutePaths.home),
                ),
                AppBottomNavItem(
                  icon: Icons.near_me_rounded,
                  label: 'Food Map',
                  isActive: true,
                  onTap: () {},
                ),
                AppBottomNavItem(
                  icon: Icons.add,
                  label: '',
                  isCenter: true,
                  onTap: () => context.push(RoutePaths.createListing),
                ),
                AppBottomNavItem(
                  icon: Icons.auto_awesome_rounded,
                  label: 'AI Copilot',
                  onTap: () => context.go(RoutePaths.recipeCopilot),
                ),
                AppBottomNavItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Profile',
                  onTap: () => context.push(RoutePaths.profile),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Map builder ────────────────────────────────────────────────────────────

  Widget _buildMap({
    required List<FoodListing> visibleListings,
    required LatLng? userLatLng,
    required RouteParams? routeParams,
  }) {
    final filter = ref.watch(searchFilterProvider);
    final radiusMeters = filter.radiusKm * 1000.0;

    return FlutterMap(
      mapController: _mapController,
      options: const MapOptions(
        initialCenter: _kDefaultCenter,
        initialZoom: 14.5,
        minZoom: 3,
        maxZoom: 18,
      ),
      children: [
        // ── OSM DE Tile (CORS-friendly, miễn phí & không cần API key) ───────
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
          fallbackUrl:
              'https://{s}.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
          userAgentPackageName: 'com.example.optimeal',
          // Tile lỗi (mất mạng): nuốt lỗi, không crash
          errorTileCallback: (tile, error, stackTrace) {},
        ),

        // ── Ghi nguồn bản đồ (bắt buộc theo ToS OpenStreetMap) ───────────────
        const RichAttributionWidget(
          attributions: [
            TextSourceAttribution('© OpenStreetMap contributors'),
          ],
          alignment: AttributionAlignment.bottomLeft,
        ),

        // ── Vòng bán kính tìm kiếm ───────────────────────────────────────────
        if (userLatLng != null)
          CircleLayer(
            circles: [
              CircleMarker(
                point: userLatLng,
                radius: radiusMeters,
                useRadiusInMeter: true,
                color: AppColors.primary.withValues(alpha: 0.06),
                borderColor: AppColors.primary.withValues(alpha: 0.22),
                borderStrokeWidth: 1.5,
              ),
            ],
          ),

        // ── Polyline tuyến đường OSRM ────────────────────────────────────────
        if (routeParams != null) _RoutePolylineLayer(params: routeParams),

        // ── Marker món ăn ────────────────────────────────────────────────────
        MarkerLayer(
          markers: [
            for (final listing in visibleListings)
              Marker(
                point: LatLng(listing.latitude, listing.longitude),
                width: 72,
                height: 72,
                child: Tooltip(
                  richMessage: _listingPreview(listing),
                  waitDuration: const Duration(milliseconds: 250),
                  showDuration: const Duration(seconds: 8),
                  preferBelow: false,
                  verticalOffset: 20,
                  constraints: const BoxConstraints(maxWidth: 280),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLowest,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x29000000),
                          blurRadius: 16,
                          offset: Offset(0, 5)),
                    ],
                  ),
                  textStyle: const TextStyle(
                      color: AppColors.onSurface, fontSize: 12, height: 1.35),
                  child: MapPinWidget(
                    data: MapPinData(
                      id: listing.id,
                      label: listing.title,
                      icon: listing.category.isCharityMealPoint
                          ? Icons.volunteer_activism_rounded
                          : Icons.fastfood_rounded,
                      pinColor: listing.category.isCharityMealPoint
                          ? AppColors.primary
                          : AppColors.secondary,
                      ringColor: listing.category.isCharityMealPoint
                          ? AppColors.primaryFixed
                          : AppColors.secondaryFixed,
                      isPulsing: listing.isExpiringSoon,
                    ),
                    animation:
                        listing.isExpiringSoon ? _beaconController : null,
                    onTap: () => _openListingSheet(listing),
                    showLabel: false,
                  ),
                ),
              ),
          ],
        ),

        // ── Marker vị trí người dùng ─────────────────────────────────────────
        if (userLatLng != null)
          MarkerLayer(
            markers: [
              Marker(
                point: userLatLng,
                width: 60,
                height: 60,
                child: UserLocationBeacon(animation: _beaconController),
              ),
            ],
          ),
      ],
    );
  }

  InlineSpan _listingPreview(FoodListing listing) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final price = listing.condition.isFree
        ? (isEnglish ? 'Free' : 'Miễn phí')
        : '${listing.price?.toStringAsFixed(0) ?? '?'} đ';
    final shortDescription = _previewSnippet(listing.description.trim(), 110);
    return TextSpan(children: [
      TextSpan(
        text: listing.title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
      TextSpan(
        text: '\n${listing.ownerName}',
        style: const TextStyle(color: AppColors.onSurfaceVariant),
      ),
      TextSpan(text: '\n${listing.category.displayName}'),
      TextSpan(
        text: '\n$price · ${listing.quantity} ${listing.unit}',
        style: const TextStyle(
            color: AppColors.primary, fontWeight: FontWeight.w600),
      ),
      TextSpan(
          text:
              '\n${isEnglish ? 'Expires' : 'Hết hạn'}: ${DateTimeUtils.formatDateTime(listing.expiresAt)}'),
      if (listing.addressText.trim().isNotEmpty)
        TextSpan(
            text:
                '\n${isEnglish ? 'Location' : 'Địa điểm'}: ${_previewSnippet(listing.addressText.trim(), 90)}'),
      if (shortDescription.isNotEmpty) TextSpan(text: '\n\n$shortDescription'),
      TextSpan(
        text: isEnglish
            ? '\n\nClick the pin for details'
            : '\n\nBấm ghim để xem chi tiết',
        style: const TextStyle(
            color: AppColors.primary, fontWeight: FontWeight.w600),
      ),
    ]);
  }

  String _previewSnippet(String value, int maxRunes) {
    final runes = value.runes;
    if (runes.length <= maxRunes) return value;
    return '${String.fromCharCodes(runes.take(maxRunes))}…';
  }
}

// ── Route polyline layer ─────────────────────────────────────────────────────

/// Lắng nghe routeProvider và vẽ polyline; không hiện gì khi loading/error
/// (trạng thái được hiển thị ở _RouteInfoChip).
class _RoutePolylineLayer extends ConsumerWidget {
  final RouteParams params;
  const _RoutePolylineLayer({required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeAsync = ref.watch(routeProvider(params));
    return routeAsync.maybeWhen(
      data: (route) => PolylineLayer(
        polylines: [
          Polyline(
            points: route.points,
            strokeWidth: 4.5,
            color: AppColors.info,
            borderStrokeWidth: 1.5,
            borderColor: Colors.white,
          ),
        ],
      ),
      orElse: SizedBox.shrink,
    );
  }
}

// ── Route info chip ──────────────────────────────────────────────────────────

/// Chip hiển thị trạng thái tuyến đường (loading / lỗi / km·phút).
class _RouteInfoChip extends ConsumerWidget {
  final RouteParams params;
  final VoidCallback onClose;
  final void Function(List<LatLng>) onFit;

  const _RouteInfoChip({
    required this.params,
    required this.onClose,
    required this.onFit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeAsync = ref.watch(routeProvider(params));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.directions_car_rounded,
            size: 16,
            color: AppColors.info,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: routeAsync.when(
              loading: () => const AppText(
                'Đang tính tuyến đường...',
                style: TextStyle(fontSize: 12),
              ),
              error: (error, _) => AppText(
                error.toString(),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.error,
                ),
                maxLines: 2,
              ),
              data: (route) {
                // Fit camera sau khi tuyến đường tải xong
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  onFit(route.points);
                });
                return AppText(
                  '${route.distanceLabel} · ${route.durationLabel}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onClose,
            child: const Icon(
              Icons.close,
              size: 16,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── GPS warning banner ────────────────────────────────────────────────────────

class _GpsWarningBanner extends StatelessWidget {
  final String message;
  const _GpsWarningBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.location_off_rounded,
            size: 14,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AppText(
              message,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
