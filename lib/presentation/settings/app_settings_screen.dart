import 'package:flutter/material.dart';

import '../../core/app_export.dart';
import '../../widgets/app_bar/appbar_leading_image.dart';
import '../../widgets/app_bar/appbar_title.dart';
import '../../widgets/app_bar/custom_app_bar.dart';

/// App settings — distinct from the Language dialog (S02-10).
class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key});

  static Widget builder(BuildContext context) => const AppSettingsScreen();

  Future<void> _openLanguage(BuildContext context) async {
    final current = PrefUtils().getLanguageCode();
    final primary = theme.colorScheme.primary;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppDs.surfaceRaised,
          title: Text(
            'lbl_language'.tr,
            style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  'lbl_language_system'.tr,
                  style: const TextStyle(color: Colors.white),
                ),
                trailing: current == null
                    ? Icon(Icons.check, color: primary)
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  await appLocaleNotifier.setLanguageCode(null);
                },
              ),
              ListTile(
                title: Text(
                  'lbl_english'.tr,
                  style: const TextStyle(color: Colors.white),
                ),
                trailing: current == 'en'
                    ? Icon(Icons.check, color: primary)
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  await appLocaleNotifier.setLanguageCode('en');
                },
              ),
              ListTile(
                title: Text(
                  'lbl_arabic'.tr,
                  style: const TextStyle(color: Colors.white),
                ),
                trailing: current == 'ar'
                    ? Icon(Icons.check, color: primary)
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  await appLocaleNotifier.setLanguageCode('ar');
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('lbl_cancel'.tr, style: TextStyle(color: primary)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppDs.surfaceBase,
        appBar: CustomAppBar(
          leading: AppbarLeadingImage(
            imagePath: ImageConstant.imgArrowLeftPrimary,
            onTap: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: AppbarTitle(text: 'lbl_settings'.tr),
        ),
        body: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: AppDs.space4.h,
            vertical: AppDs.space4.v,
          ),
          children: [
            _SettingsTile(
              icon: Icons.language_outlined,
              title: 'lbl_language'.tr,
              subtitle: 'msg_settings_language_hint'.tr,
              onTap: () => _openLanguage(context),
            ),
            _SettingsTile(
              icon: Icons.person_outline_rounded,
              title: 'lbl_profile'.tr,
              subtitle: 'msg_settings_profile_hint'.tr,
              onTap: () =>
                  NavigatorService.pushNamed(AppRoutes.profileScreen),
            ),
            _SettingsTile(
              icon: Icons.info_outline,
              title: 'lbl_about_us'.tr,
              onTap: () =>
                  NavigatorService.pushNamed(AppRoutes.aboutUsScreen),
            ),
            _SettingsTile(
              icon: Icons.help_outline_rounded,
              title: 'lbl_help_and_support'.tr,
              onTap: () =>
                  NavigatorService.pushNamed(AppRoutes.helpSupportScreen),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppDs.surfaceRaised,
      margin: EdgeInsets.only(bottom: AppDs.space2.v),
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: const TextStyle(color: AppDs.textOnDarkSecondary),
              ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white54),
        onTap: onTap,
      ),
    );
  }
}
