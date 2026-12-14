import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_paths.dart';
import '../../../../core/localization/app_locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).user;
    final locale = ref.watch(appLocaleProvider);
    final isEnglish = locale.languageCode == 'en';
    final storeId = user?.role?.isStore == true ? user!.id : null;

    return Scaffold(
      appBar: AppBar(title: AppText(isEnglish ? 'Profile' : 'Hồ sơ cá nhân')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // User Avatar & Name
            Center(
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primaryContainer,
                    child: Icon(
                      Icons.person,
                      size: 52,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    user?.displayName ??
                        (isEnglish ? 'Name not set' : 'Chưa cập nhật tên'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AppText(
                    user?.phoneNumber.isNotEmpty == true
                        ? user!.phoneNumber
                        : (user?.email ??
                            (isEnglish
                                ? 'No contact information'
                                : 'Chưa có thông tin liên hệ')),
                    style: const TextStyle(color: AppColors.textSecondaryLight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            AppText(
              isEnglish
                  ? 'Activity statistics will appear when transaction data is available.'
                  : 'Thống kê hoạt động sẽ hiển thị khi có dữ liệu giao dịch.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondaryLight),
            ),

            const SizedBox(height: 28),
            const Divider(),

            ListTile(
              leading: const Icon(
                Icons.history_rounded,
                color: AppColors.primary,
              ),
              title: AppText(
                isEnglish
                    ? 'Food exchange history'
                    : 'Lịch sử trao đổi thực phẩm',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {},
            ),
            if (storeId != null)
              ListTile(
                leading: const Icon(
                  Icons.storefront_rounded,
                  color: AppColors.primary,
                ),
                title: AppText(isEnglish ? 'Store profile' : 'Hồ sơ cửa hàng'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(
                  RoutePaths.storeProfilePath(storeId),
                ),
              ),
            ListTile(
              leading: const Icon(
                Icons.security_rounded,
                color: AppColors.primary,
              ),
              title: AppText(
                isEnglish
                    ? 'Reputation and no-show rules'
                    : 'Quy tắc uy tín & phòng tránh No-show',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {},
            ),
            ListTile(
              leading: const Icon(
                Icons.language_rounded,
                color: AppColors.primary,
              ),
              title: AppText(
                isEnglish
                    ? 'Language: English'
                    : 'Ngôn ngữ: Tiếng Việt (Mặc định)',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(RoutePaths.settings),
            ),

            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authStateProvider.notifier).signOut();
                if (context.mounted) {
                  context.go(RoutePaths.login);
                }
              },
              icon: const Icon(Icons.logout_rounded),
              label: AppText(isEnglish ? 'Log out' : 'Đăng xuất'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
