import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_paths.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/phone_number_formatter.dart';
import '../providers/auth_provider.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  final _formKey = GlobalKey<FormState>();
  UserRole _selectedRole = UserRole.individual;
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleConfirmRole() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(authStateProvider.notifier).selectRole(
          role: _selectedRole,
          displayName: _nameController.text,
          phoneNumber: _phoneController.text,
        );

    if (!mounted) return;

    if (success) {
      context.go(RoutePaths.home);
    } else {
      final error = ref.read(authStateProvider).errorMessage;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: AppText(error), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      appBar: AppBar(
        title: AppText(isEnglish ? 'Choose your role' : 'Chọn vai trò sử dụng'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(
                  isEnglish
                      ? 'How will you use OptiMeal?'
                      : 'Bạn tham gia OptiMeal với tư cách nào?',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                AppText(
                  isEnglish
                      ? 'This helps us tailor the food-sharing experience to you.'
                      : 'Điều này giúp chúng tôi cá nhân hóa trải nghiệm chia sẻ thực phẩm phù hợp với bạn.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 28),

                // Individual Card Option
                _buildRoleCard(
                  role: UserRole.individual,
                  title: isEnglish
                      ? 'Individual / Household'
                      : 'Cá nhân / Hộ gia đình',
                  description: isEnglish
                      ? 'Share surplus food or find free and affordable meals nearby.'
                      : 'Chia sẻ thức ăn còn dư hoặc tìm kiếm món ăn miễn phí/giá rẻ quanh bạn.',
                  icon: Icons.person_rounded,
                ),

                const SizedBox(height: 16),

                // Store Card Option
                _buildRoleCard(
                  role: UserRole.store,
                  title: isEnglish
                      ? 'Store / Restaurant / Supermarket'
                      : 'Cửa hàng / Nhà hàng / Siêu thị',
                  description: isEnglish
                      ? 'Rescue end-of-day food and reduce waste at your business.'
                      : 'Tiệm bánh, quán ăn, siêu thị muốn giải cứu thực phẩm cuối ngày và giảm lãng phí.',
                  icon: Icons.storefront_rounded,
                ),

                const SizedBox(height: 16),

                // Charity Kitchen Card Option
                _buildRoleCard(
                  role: UserRole.charityKitchen,
                  title: isEnglish
                      ? 'Community Kitchen / Charity'
                      : 'Bếp ăn từ thiện / Điểm thiện nguyện',
                  description: isEnglish
                      ? 'Receive bulk ingredients to prepare charity meals and share free meal locations.'
                      : 'Nhận mẻ nguyên liệu số lượng lớn để nấu suất ăn từ thiện và chia sẻ điểm phát cơm miễn phí.',
                  icon: Icons.volunteer_activism_rounded,
                ),

                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: _selectedRole == UserRole.store
                        ? (isEnglish
                            ? 'Store / business name'
                            : 'Tên cửa hàng / thương hiệu')
                        : _selectedRole == UserRole.charityKitchen
                            ? (isEnglish
                                ? 'Charity / organization name'
                                : 'Tên bếp ăn từ thiện / Tổ chức')
                            : (isEnglish ? 'Your name' : 'Họ và tên của bạn'),
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? (isEnglish
                          ? 'Please enter your name'
                          : 'Vui lòng nhập tên của bạn')
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+(). -]')),
                  ],
                  decoration: InputDecoration(
                    labelText:
                        localizeAppText(context, 'Số điện thoại liên hệ'),
                    hintText: localizeAppText(context, 'Ví dụ: 0912345678'),
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                  validator: (value) =>
                      normalizeVietnamesePhoneNumber(value?.trim() ?? '') ==
                              null
                          ? localizeAppText(
                              context,
                              'Số điện thoại Việt Nam không hợp lệ. Hãy nhập đủ 10 chữ số.',
                            )
                          : null,
                ),
                const SizedBox(height: 32),
                PrimaryButton(
                  label: isEnglish ? 'Get started' : 'Bắt đầu sử dụng',
                  isLoading: authState.isLoading,
                  onPressed: _handleConfirmRole,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required UserRole role,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == role;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedRole = role;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainer.withValues(alpha: 0.4)
              : Colors.white,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.borderLight,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    isSelected ? AppColors.primary : AppColors.backgroundLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? AppColors.primaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AppText(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondaryLight,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            RadioGroup<UserRole>(
              groupValue: _selectedRole,
              onChanged: (val) {
                if (val != null) setState(() => _selectedRole = val);
              },
              child: Radio<UserRole>(
                value: role,
                activeColor: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
