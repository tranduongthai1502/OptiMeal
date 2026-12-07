import 'dart:async';

import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../listings/domain/entities/food_listing.dart';
import '../../../listings/presentation/providers/listings_provider.dart';
import '../../../listings/presentation/widgets/listing_card.dart';
import '../../../map_search/presentation/providers/location_provider.dart';
import '../widgets/donor_callout_banner.dart';
import '../widgets/home_dashboard_app_bar.dart';
import '../widgets/quick_actions_row.dart';

/// Home Dashboard — entry screen shown after successful login.
///
/// Responsibilities:
///   • Render community impact metrics
///   • Expose quick-action shortcuts (Pin Surplus, Food Map, AI Copilot, Scan QR)
///   • Render the nearby rescue food feed with hold/reserve state
///   • Provide bottom navigation
///
/// State is minimal: only filter selection + per-card hold/reserve status.
/// All widgets are imported from features/home/presentation/widgets/.
class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  Timer? _expiryRefreshTimer;

  @override
  void initState() {
    super.initState();
    // Một listing có thể hết hạn sau khi Home đã tải xong dữ liệu.
    // Rebuild định kỳ để card biến mất ngay cả khi Firestore chưa có snapshot mới.
    _expiryRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _expiryRefreshTimer?.cancel();
    super.dispose();
  }

  // ── Quick-action data (defined here so context.push is accessible) ─────────

  List<QuickAction> _buildQuickActions() {
    return [
      QuickAction(
        bgColor: AppColors.primaryFixed,
        iconColor: AppColors.onPrimaryFixed,
        icon: Icons.add_location_alt_rounded,
        label: 'Pin Surplus',
        onTap: () => context.push(RoutePaths.createListing),
      ),
      QuickAction(
        bgColor: AppColors.secondaryFixed,
        iconColor: AppColors.onSecondaryFixed,
        icon: Icons.radar_rounded,
        label: 'Food Map',
        onTap: () => context.go(RoutePaths.mapSearch),
      ),
      QuickAction(
        bgColor: AppColors.surfaceHigh,
        iconColor: AppColors.primary,
        icon: Icons.soup_kitchen_rounded,
        label: 'AI Copilot',
        badge: 'New',
        onTap: () => context.go(RoutePaths.recipeCopilot),
      ),
      QuickAction(
        bgColor: AppColors.surfaceLow,
        iconColor: AppColors.onSurface,
        icon: Icons.qr_code_scanner_rounded,
        label: 'Scan QR',
        onTap: () => context.push(RoutePaths.qrScannerPath('active')),
      ),
    ];
  }

  // ── Bottom-nav items ────────────────────────────────────────────────────────

  List<AppBottomNavItem> _buildNavItems() {
    return [
      AppBottomNavItem(
        icon: Icons.eco,
        label: 'Home',
        isActive: true,
        onTap: () {},
      ),
      AppBottomNavItem(
        icon: Icons.near_me_outlined,
        label: 'Food Map',
        onTap: () => context.go(RoutePaths.mapSearch),
      ),
      AppBottomNavItem(
        icon: Icons.add,
        label: '',
        isCenter: true,
        onTap: () => context.push(RoutePaths.createListing),
      ),
      AppBottomNavItem(
        icon: Icons.auto_awesome_outlined,
        label: 'AI Copilot',
        onTap: () => context.go(RoutePaths.recipeCopilot),
      ),
      AppBottomNavItem(
        icon: Icons.person_outline,
        label: 'Profile',
        onTap: () => context.push(RoutePaths.profile),
      ),
    ];
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final locationState = ref.watch(locationProvider);
    final user = ref.watch(authStateProvider).user;
    final accountLabel = user != null
        ? (user.displayName != null && user.displayName!.isNotEmpty
            ? user.displayName
            : (user.phoneNumber.isNotEmpty
                ? user.phoneNumber
                : (isEnglish ? 'Signed in' : 'Đã đăng nhập')))
        : (isEnglish ? 'Not signed in' : 'Chưa đăng nhập');
    final locationLabel = locationState.hasPosition
        ? accountLabel
        : (isEnglish
            ? 'Enable location to find food near you'
            : 'Bật định vị để tìm món gần bạn');

    return Scaffold(
      backgroundColor: AppColors.bgSurface,
      // ── Bottom nav ghim cứng — Scaffold tự tính safe-area ──
      bottomNavigationBar: AppBottomNavBar(
        items: _buildNavItems(),
        centerIndex: 2,
      ),
      body: Stack(
        children: [
          // ── Scrollable content với kéo để làm mới (Pull to refresh) ──
          RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(nearbyListingsProvider);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              // top: chỗ cho app bar (~58 + safe area top)
              // bottom: chỗ cho bottom nav (70) + device safe area
              padding: EdgeInsets.only(
                top: 72,
                bottom: 70 + bottomInset + 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Quick actions
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: QuickActionsRow(actions: _buildQuickActions()),
                  ),
                  const SizedBox(height: 18),

                  if (user != null) ...[
                    _reservedSection(
                      title: 'Đang chờ bạn bàn giao',
                      listings:
                          ref.watch(ownedReservedListingsProvider(user.id)),
                      buttonLabel: 'Mở lượt giao hàng',
                    ),
                    _reservedSection(
                      title: 'Đơn bạn đang giữ chỗ',
                      listings:
                          ref.watch(receivedReservedListingsProvider(user.id)),
                      buttonLabel: 'Xem mã nhận hàng',
                    ),
                  ],

                  // Section header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: SectionHeader(
                      title: 'Tin thực phẩm đang có',
                      onSeeAll: () => context.go(RoutePaths.mapSearch),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: ref.watch(nearbyListingsProvider).when(
                          loading: () => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          error: (error, _) => AppText(
                            'Không tải được tin thực phẩm: $error',
                            style: const TextStyle(color: AppColors.error),
                          ),
                          data: (listings) {
                            final activeListings = listings
                                .where((listing) => listing.isStillValid)
                                .toList();
                            if (activeListings.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24.0),
                                child: AppText(
                                  'Chưa có tin thực phẩm nào được ghim. Bạn hãy là người đầu tiên ghim thực phẩm nhé!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textSecondaryLight,
                                  ),
                                ),
                              );
                            }
                            return Column(
                              children: [
                                for (final listing in activeListings)
                                  ListingCard(
                                    listing: listing,
                                    onTap: () => context.push(
                                      RoutePaths.listingDetailPath(listing.id),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                  ),
                  const SizedBox(height: 14),

                  // Donor callout
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: DonorCalloutBanner(
                      onPostNow: () => context.push(RoutePaths.createListing),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Fixed top app-bar (overlay trên scroll content) ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: HomeDashboardAppBar(
                locationLabel: locationLabel,
                onLocationTap: () => context.go(RoutePaths.mapSearch),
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
          ),
        ],
      ),
    );
  }

  Widget _reservedSection({
    required String title,
    required AsyncValue<List<FoodListing>> listings,
    required String buttonLabel,
  }) {
    final items = listings.valueOrNull ?? const <FoodListing>[];
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(title,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final listing in items)
            Card(
              child: ListTile(
                title: AppText(listing.title),
                subtitle: AppText(buttonLabel),
                trailing: const Icon(Icons.qr_code_rounded),
                onTap: () => context.push(
                  RoutePaths.reservationDetailPath(listing.reservationId!),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
