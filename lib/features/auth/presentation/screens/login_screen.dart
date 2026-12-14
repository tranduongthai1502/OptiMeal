import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../widgets/google_sign_in_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _showGoogleSuccess = false;

  Future<void> _signInWithGoogle(BuildContext context, WidgetRef ref) async {
    final success =
        await ref.read(authStateProvider.notifier).signInWithGoogle();
    if (!context.mounted) return;

    if (success) {
      setState(() => _showGoogleSuccess = true);
      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (!context.mounted) return;
      final hasSelectedRole =
          ref.read(authStateProvider).user?.hasSelectedRole ?? false;
      // Firebase's auth stream can redirect away from /login before this
      // callback runs. Decide onboarding from the profile returned by the
      // completed Google sign-in and navigate there explicitly for new users.
      context.go(
        hasSelectedRole ? RoutePaths.loginSuccess : RoutePaths.onboardingRole,
      );
      return;
    }

    final message = ref.read(authStateProvider).errorMessage;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: AppText(message), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  Center(
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 120,
                      height: 120,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.eco_rounded,
                        size: 56,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    isEnglish
                        ? 'Share food. Reduce waste.'
                        : AppConstants.appTagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 48),
                  AppText(
                    isEnglish ? 'Sign in / Sign up' : 'Đăng nhập / Đăng ký',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  AppText(
                    isEnglish
                        ? 'Continue to OptiMeal with your Google account.'
                        : 'Dùng tài khoản Google để tiếp tục với OptiMeal.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: GoogleSignInButton(
                      onPressed: authState.isLoading || _showGoogleSuccess
                          ? null
                          : () => _signInWithGoogle(context, ref),
                      isLoading: authState.isLoading,
                      isSuccess: _showGoogleSuccess,
                    ),
                  ),
                  const SizedBox(height: 24),
                  AppText(
                    isEnglish
                        ? 'By signing in, you agree to OptiMeal’s Terms of Use and sustainable food protection policy.'
                        : 'Bằng việc đăng nhập, bạn đồng ý với Điều khoản sử dụng và Chính sách bảo vệ thực phẩm bền vững của OptiMeal.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryLight,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
