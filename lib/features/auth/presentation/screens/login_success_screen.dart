import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../providers/auth_provider.dart';

class LoginSuccessScreen extends ConsumerStatefulWidget {
  const LoginSuccessScreen({super.key});

  @override
  ConsumerState<LoginSuccessScreen> createState() => _LoginSuccessScreenState();
}

class _LoginSuccessScreenState extends ConsumerState<LoginSuccessScreen> {
  bool _navigationScheduled = false;

  void _continue() {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;
    context.go(
      user.hasSelectedRole ? RoutePaths.home : RoutePaths.onboardingRole,
    );
  }

  void _scheduleNextStep() {
    if (_navigationScheduled) return;
    _navigationScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _continue();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final canContinue = !authState.isLoading && authState.user != null;
    if (canContinue) _scheduleNextStep();
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 112,
                height: 112,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 64,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 32),
              AppText(
                isEnglish ? 'Signed in successfully!' : 'Đăng nhập thành công!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              AppText(
                isEnglish
                    ? 'Your account is verified. Welcome to OptiMeal.'
                    : 'Tài khoản của bạn đã được xác thực. Chào mừng bạn đến với OptiMeal.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textSecondaryLight,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  label: isEnglish ? 'Continue' : 'Tiếp tục',
                  icon: Icons.arrow_forward_rounded,
                  isLoading: !canContinue,
                  onPressed: canContinue ? _continue : null,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
