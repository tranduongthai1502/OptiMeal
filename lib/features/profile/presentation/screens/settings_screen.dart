import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_locale_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(appLocaleProvider);
    final isEnglish = locale.languageCode == 'en';

    return Scaffold(
      appBar: AppBar(
        title: AppText(isEnglish ? 'Settings' : 'Cài đặt'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppText(
            isEnglish ? 'Language' : 'Ngôn ngữ',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          AppText(
            isEnglish
                ? 'Choose the language used by OptiMeal.'
                : 'Chọn ngôn ngữ hiển thị của OptiMeal.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: RadioGroup<String>(
              groupValue: locale.languageCode,
              onChanged: (value) {
                if (value != null) {
                  ref.read(appLocaleProvider.notifier).setLanguage(value);
                }
              },
              child: Column(
                children: [
                  RadioListTile<String>(
                    value: 'vi',
                    title: const AppText('Tiếng Việt'),
                    subtitle: AppText(isEnglish ? 'Default' : 'Mặc định'),
                    secondary:
                        const AppText('🇻🇳', style: TextStyle(fontSize: 22)),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  const RadioListTile<String>(
                    value: 'en',
                    title: AppText('English'),
                    secondary: AppText('🇺🇸', style: TextStyle(fontSize: 22)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
