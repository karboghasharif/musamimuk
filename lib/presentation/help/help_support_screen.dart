import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_export.dart';
import '../../core/utils/app_toast.dart';
import '../../widgets/app_bar/appbar_leading_image.dart';
import '../../widgets/app_bar/appbar_title.dart';
import '../../widgets/app_bar/custom_app_bar.dart';
import '../about_us_screen/about_us_screen.dart';

/// Help & Support — distinct from About Us (S02-10 / S23-11).
class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static Widget builder(BuildContext context) => const HelpSupportScreen();

  Future<void> _openUri(BuildContext context, Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        showAppToast(
          'msg_could_not_open_link'.tr,
          type: ToastificationType.error,
        );
      }
    } catch (_) {
      if (context.mounted) {
        showAppToast(
          'msg_could_not_open_link'.tr,
          type: ToastificationType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = theme.colorScheme.primary;

    return SafeArea(
      child: Scaffold(
        backgroundColor: AppDs.surfaceBase,
        appBar: CustomAppBar(
          leading: AppbarLeadingImage(
            imagePath: ImageConstant.imgArrowLeftPrimary,
            onTap: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: AppbarTitle(text: 'lbl_help_and_support'.tr),
        ),
        body: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: AppDs.space6.h,
            vertical: AppDs.space4.v,
          ),
          children: [
            Icon(Icons.support_agent_rounded, size: 64.adaptSize, color: primary),
            SizedBox(height: AppDs.space4.v),
            AppText(
              'lbl_help_and_support'.tr,
              variant: AppTextVariant.heading,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppDs.space2.v),
            AppText(
              'msg_help_and_support_subtitle'.tr,
              variant: AppTextVariant.body,
              textAlign: TextAlign.center,
              color: AppDs.textOnDarkSecondary,
            ),
            SizedBox(height: AppDs.space8.v),
            _ContactTile(
              icon: Icons.phone_outlined,
              label: 'lbl_phone'.tr,
              value: kSupportPhoneDisplay,
              onTap: () => _openUri(
                context,
                Uri(scheme: 'tel', path: kSupportPhoneTel),
              ),
            ),
            SizedBox(height: AppDs.space3.v),
            _ContactTile(
              icon: Icons.email_outlined,
              label: 'lbl_email'.tr,
              value: kSupportEmail,
              onTap: () => _openUri(
                context,
                Uri(
                  scheme: 'mailto',
                  path: kSupportEmail,
                ),
              ),
            ),
            SizedBox(height: AppDs.space8.v),
            TextButton(
              onPressed: () =>
                  NavigatorService.pushNamed(AppRoutes.aboutUsScreen),
              child: Text('lbl_about_us'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppDs.surfaceRaised,
      borderRadius: BorderRadius.circular(AppDs.radiusMd.adaptSize),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDs.radiusMd.adaptSize),
        child: Padding(
          padding: EdgeInsets.all(AppDs.space4.h),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              SizedBox(width: AppDs.space3.h),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppDs.textOnDarkSecondary,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.open_in_new, color: Colors.white54, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
