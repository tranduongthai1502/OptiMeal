// Lucian UX/UI Prompt #408 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#408
import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';

import '../../../../core/theme/app_colors.dart';

class AccountMenuButton extends StatefulWidget {
  const AccountMenuButton({
    required this.displayName,
    required this.email,
    required this.phoneNumber,
    required this.avatarUrl,
    required this.onProfile,
    required this.onSettings,
    required this.onHelp,
    required this.onLogout,
    super.key,
  });

  final String? displayName;
  final String? email;
  final String? phoneNumber;
  final String? avatarUrl;
  final VoidCallback onProfile;
  final VoidCallback onSettings;
  final VoidCallback onHelp;
  final VoidCallback onLogout;

  @override
  State<AccountMenuButton> createState() => _AccountMenuButtonState();
}

class _AccountMenuButtonState extends State<AccountMenuButton> {
  final MenuController _menuController = MenuController();
  bool _isOpen = false;

  String get _name {
    final name = widget.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return widget.email?.trim().isNotEmpty == true
        ? widget.email!.trim()
        : 'OptiMeal';
  }

  String get _contact {
    final email = widget.email?.trim();
    if (email != null && email.isNotEmpty) return email;
    final phone = widget.phoneNumber?.trim();
    if (phone != null && phone.isNotEmpty) return phone;
    return Localizations.localeOf(context).languageCode == 'en'
        ? 'Account information'
        : 'Thông tin tài khoản';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final avatarUrl = widget.avatarUrl?.trim();

    return MenuAnchor(
      controller: _menuController,
      alignmentOffset: const Offset(0, 8),
      onOpen: () => setState(() => _isOpen = true),
      onClose: () => setState(() => _isOpen = false),
      menuChildren: [
        _StaggeredAccountHeader(
          isOpen: _isOpen,
          name: _name,
          contact: _contact,
        ),
        const Divider(height: 1, indent: 10, endIndent: 10),
        _StaggeredMenuItem(
          isOpen: _isOpen,
          delay: const Duration(milliseconds: 105),
          child: MenuItemButton(
            leadingIcon: const Icon(Icons.person_outline_rounded),
            onPressed: widget.onProfile,
            child: AppText(isEnglish ? 'Profile' : 'Hồ sơ'),
          ),
        ),
        _StaggeredMenuItem(
          isOpen: _isOpen,
          delay: const Duration(milliseconds: 140),
          child: MenuItemButton(
            leadingIcon: const Icon(Icons.settings_outlined),
            onPressed: widget.onSettings,
            child: AppText(isEnglish ? 'Settings' : 'Cài đặt'),
          ),
        ),
        _StaggeredMenuItem(
          isOpen: _isOpen,
          delay: const Duration(milliseconds: 175),
          child: MenuItemButton(
            leadingIcon: const Icon(Icons.help_outline_rounded),
            onPressed: widget.onHelp,
            child: AppText(isEnglish ? 'Help' : 'Trợ giúp'),
          ),
        ),
        const Divider(height: 1, indent: 10, endIndent: 10),
        _StaggeredMenuItem(
          isOpen: _isOpen,
          delay: const Duration(milliseconds: 245),
          child: MenuItemButton(
            leadingIcon: const Icon(
              Icons.logout_rounded,
              color: AppColors.error,
            ),
            onPressed: widget.onLogout,
            style: MenuItemButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: AppText(isEnglish ? 'Log out' : 'Đăng xuất'),
          ),
        ),
      ],
      builder: (context, controller, child) => IconButton(
        tooltip: _isOpen
            ? (isEnglish ? 'Close account menu' : 'Đóng menu tài khoản')
            : (isEnglish ? 'Open account menu' : 'Mở menu tài khoản'),
        onPressed: controller.isOpen ? controller.close : controller.open,
        icon: Semantics(
          label: isEnglish
              ? 'Account menu for $_name'
              : 'Menu tài khoản của $_name',
          button: true,
          expanded: _isOpen,
          child: CircleAvatar(
            radius: 17,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            foregroundColor: theme.colorScheme.primary,
            child: avatarUrl == null || avatarUrl.isEmpty
                ? const Icon(Icons.person, size: 20)
                : ClipOval(
                    child: Image.network(
                      avatarUrl,
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.person,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
          ),
        ),
        style: IconButton.styleFrom(
          backgroundColor: _isOpen
              ? theme.colorScheme.primary.withValues(alpha: 0.08)
              : Colors.transparent,
        ),
      ),
    );
  }
}

class _StaggeredAccountHeader extends StatelessWidget {
  const _StaggeredAccountHeader({
    required this.isOpen,
    required this.name,
    required this.contact,
  });

  final bool isOpen;
  final String name;
  final String contact;

  @override
  Widget build(BuildContext context) => _StaggeredMenuItem(
        isOpen: isOpen,
        delay: const Duration(milliseconds: 70),
        child: SizedBox(
          width: 232,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 3),
                AppText(
                  contact,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _StaggeredMenuItem extends StatefulWidget {
  const _StaggeredMenuItem({
    required this.isOpen,
    required this.delay,
    required this.child,
  });

  final bool isOpen;
  final Duration delay;
  final Widget child;

  @override
  State<_StaggeredMenuItem> createState() => _StaggeredMenuItemState();
}

class _StaggeredMenuItemState extends State<_StaggeredMenuItem> {
  bool _visible = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _scheduleVisibility(widget.isOpen);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    if (_reduceMotion && widget.isOpen) _visible = true;
  }

  @override
  void didUpdateWidget(covariant _StaggeredMenuItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isOpen != widget.isOpen) {
      _scheduleVisibility(widget.isOpen);
    }
  }

  void _scheduleVisibility(bool visible) {
    if (!visible) {
      _visible = false;
      return;
    }
    if (_reduceMotion) {
      _visible = true;
      return;
    }
    _visible = false;
    Future<void>.delayed(widget.delay, () {
      if (mounted && widget.isOpen) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final duration =
        _reduceMotion ? Duration.zero : const Duration(milliseconds: 350);
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration:
          _reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, -0.08),
        duration: duration,
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}
