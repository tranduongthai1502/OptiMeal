import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:optimeal/core/localization/app_text.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../map_search/presentation/providers/location_provider.dart';
import 'account_menu_button.dart';

/// Sticky top app-bar for the Home dashboard.
/// Shows the brand logo, location selector, notification badge, and avatar.
class HomeDashboardAppBar extends ConsumerWidget {
  final String? locationLabel;
  final int notificationCount;
  final VoidCallback? onLocationTap;
  final VoidCallback? onNotificationTap;
  final VoidCallback onProfileTap;
  final VoidCallback onSettingsTap;
  final VoidCallback onHelpTap;
  final VoidCallback onLogoutTap;
  final String? displayName;
  final String? email;
  final String? phoneNumber;
  final String? avatarUrl;

  const HomeDashboardAppBar({
    super.key,
    this.locationLabel,
    this.notificationCount = 0,
    this.onLocationTap,
    this.onNotificationTap,
    required this.onProfileTap,
    required this.onSettingsTap,
    required this.onHelpTap,
    required this.onLogoutTap,
    this.displayName,
    this.email,
    this.phoneNumber,
    this.avatarUrl,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final locationState = ref.watch(locationProvider);
    final showLocationAction =
        kIsWeb && !locationState.isPrecise && !locationState.isLoading;
    return Container(
      color: AppColors.bgSurface.withValues(alpha: 0.95),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Brand logo (falls back to icon+text)
          Image.asset(
            'assets/images/logo.png',
            height: 38,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Row(
              children: [
                Icon(Icons.eco, color: AppColors.primary, size: 28),
                SizedBox(width: 4),
                AppText(
                  'OptiMeal',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Location selector
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: InkWell(
                    onTap: onLocationTap,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on,
                              color: AppColors.primary, size: 20),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppText(
                                  isEnglish
                                      ? 'Location / Account'
                                      : 'Vị trí / Tài khoản',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                AppText(
                                  locationLabel ??
                                      (isEnglish
                                          ? 'Location unavailable'
                                          : 'Chưa xác định vị trí'),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (onLocationTap != null)
                            const Icon(Icons.keyboard_arrow_down,
                                size: 18, color: AppColors.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
                ),
                if (showLocationAction)
                  MediaQuery.sizeOf(context).width >= 650
                      ? TextButton.icon(
                          onPressed: () => _retryLocation(context, ref),
                          icon: const Icon(Icons.my_location_rounded, size: 17),
                          label: AppText(
                              isEnglish ? 'Enable location' : 'Bật vị trí'),
                        )
                      : IconButton(
                          onPressed: () => _retryLocation(context, ref),
                          tooltip: isEnglish ? 'Enable location' : 'Bật vị trí',
                          icon: const Icon(Icons.my_location_rounded,
                              color: AppColors.primary),
                        ),
              ],
            ),
          ),

          // Notification bell + Profile avatar
          Row(
            children: [
              if (onNotificationTap != null)
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.notifications_outlined,
                        color: AppColors.onSurfaceVariant,
                      ),
                      onPressed: onNotificationTap,
                    ),
                    if (notificationCount > 0)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: AppColors.notificationBadge,
                            shape: BoxShape.circle,
                          ),
                          child: AppText(
                            '$notificationCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              AccountMenuButton(
                displayName: displayName,
                email: email,
                phoneNumber: phoneNumber,
                avatarUrl: avatarUrl,
                onProfile: onProfileTap,
                onSettings: onSettingsTap,
                onHelp: onHelpTap,
                onLogout: onLogoutTap,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _retryLocation(BuildContext context, WidgetRef ref) async {
    await ref.read(locationProvider.notifier).refresh();
    if (!context.mounted || !ref.read(locationProvider).permissionDenied) {
      return;
    }
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title:
            AppText(isEnglish ? 'Enable location access' : 'Bật quyền vị trí'),
        content: AppText(
          isEnglish
              ? 'The browser is blocking location for this site. Click the icon to the left of the address bar, open Site settings, set Location to Allow, then reload this page.'
              : 'Trình duyệt đang chặn vị trí của trang này. Bấm biểu tượng bên trái thanh địa chỉ, mở Cài đặt trang web, đổi Vị trí thành Cho phép, rồi tải lại trang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: AppText(isEnglish ? 'Got it' : 'Đã hiểu'),
          ),
        ],
      ),
    );
  }
}
