import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

import '../../core/app_export.dart';
import '../../core/utils/app_toast.dart';
import '../../data/services/ai_content_report_service.dart';
import 'ai_studio_shared.dart';

/// Reasons shown in the in-app AI content report sheet (Play policy).
const List<({String id, String labelKey})> kAiContentReportReasons = [
  (id: 'offensive', labelKey: 'lbl_ai_report_reason_offensive'),
  (id: 'sexual', labelKey: 'lbl_ai_report_reason_sexual'),
  (id: 'violence', labelKey: 'lbl_ai_report_reason_violence'),
  (id: 'hate', labelKey: 'lbl_ai_report_reason_hate'),
  (id: 'self_harm', labelKey: 'lbl_ai_report_reason_self_harm'),
  (id: 'illegal', labelKey: 'lbl_ai_report_reason_illegal'),
  (id: 'spam', labelKey: 'lbl_ai_report_reason_spam'),
  (id: 'other', labelKey: 'lbl_ai_report_reason_other'),
];

/// Opens an in-app sheet to flag offensive AI-generated content.
Future<void> showAiContentReportSheet({
  required BuildContext context,
  required String feature,
  String? provider,
  String? assetId,
  String? prompt,
  String? outputExcerpt,
}) async {
  await showAppModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return _AiContentReportSheet(
        feature: feature,
        provider: provider,
        assetId: assetId,
        prompt: prompt,
        outputExcerpt: outputExcerpt,
      );
    },
  );
}

/// Compact flag control shown next to AI results.
class AiContentReportButton extends StatelessWidget {
  const AiContentReportButton({
    super.key,
    required this.feature,
    this.provider,
    this.assetId,
    this.prompt,
    this.outputExcerpt,
    this.compact = false,
  });

  final String feature;
  final String? provider;
  final String? assetId;
  final String? prompt;
  final String? outputExcerpt;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return IconButton(
        tooltip: 'lbl_ai_report_content'.tr,
        onPressed: () => showAiContentReportSheet(
          context: context,
          feature: feature,
          provider: provider,
          assetId: assetId,
          prompt: prompt,
          outputExcerpt: outputExcerpt,
        ),
        icon: Icon(
          Icons.flag_outlined,
          color: AppDs.textOnDarkSecondary,
          size: 22.adaptSize,
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: () => showAiContentReportSheet(
        context: context,
        feature: feature,
        provider: provider,
        assetId: assetId,
        prompt: prompt,
        outputExcerpt: outputExcerpt,
      ),
      icon: const Icon(Icons.flag_outlined, size: 18),
      label: Text('lbl_ai_report_content'.tr),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppDs.textOnDarkPrimary,
        side: const BorderSide(color: AiStudioChrome.hairline),
        minimumSize: Size(0, 44.v),
      ),
    );
  }
}

/// Always-visible in-app report strip for AI Studio screens (Play reviewers).
class AiContentReportBanner extends StatelessWidget {
  const AiContentReportBanner({
    super.key,
    required this.feature,
    this.provider,
    this.prompt,
    this.outputExcerpt,
    this.assetId,
  });

  final String feature;
  final String? provider;
  final String? prompt;
  final String? outputExcerpt;
  final String? assetId;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(AppDs.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDs.radiusMd),
        onTap: () => showAiContentReportSheet(
          context: context,
          feature: feature,
          provider: provider,
          prompt: prompt,
          outputExcerpt: outputExcerpt,
          assetId: assetId,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppDs.space3.h,
            vertical: AppDs.space2.v + 2,
          ),
          child: Row(
            children: [
              Icon(
                Icons.flag_outlined,
                color: AiStudioChrome.accent,
                size: 20.adaptSize,
              ),
              SizedBox(width: AppDs.space2.h),
              Expanded(
                child: Text(
                  'msg_ai_report_hint'.tr,
                  style: TextStyle(
                    color: AppDs.textOnDarkSecondary,
                    fontSize: 12.fSize,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'lbl_ai_report_content'.tr,
                style: TextStyle(
                  color: AiStudioChrome.accent,
                  fontSize: 13.fSize,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiContentReportSheet extends StatefulWidget {
  const _AiContentReportSheet({
    required this.feature,
    this.provider,
    this.assetId,
    this.prompt,
    this.outputExcerpt,
  });

  final String feature;
  final String? provider;
  final String? assetId;
  final String? prompt;
  final String? outputExcerpt;

  @override
  State<_AiContentReportSheet> createState() => _AiContentReportSheetState();
}

class _AiContentReportSheetState extends State<_AiContentReportSheet> {
  final _detailsCtrl = TextEditingController();
  final _service = AiContentReportService();
  String _reason = kAiContentReportReasons.first.id;
  bool _busy = false;

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _service.submit(
        feature: widget.feature,
        reason: _reason,
        provider: widget.provider,
        assetId: widget.assetId,
        prompt: widget.prompt,
        outputExcerpt: widget.outputExcerpt,
        details: _detailsCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppToast(
        'msg_ai_report_submitted'.tr,
        type: ToastificationType.success,
      );
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        'msg_ai_report_failed'.tr,
        type: ToastificationType.error,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppDs.space4.h,
          AppDs.space2.v,
          AppDs.space4.h,
          AppDs.space4.v + bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'lbl_ai_report_title'.tr,
              style: TextStyle(
                color: AppDs.textOnDarkPrimary,
                fontSize: 18.fSize,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: AppDs.space2.v),
            Text(
              'msg_ai_report_subtitle'.tr,
              style: TextStyle(
                color: AppDs.textOnDarkSecondary,
                fontSize: 13.fSize,
                height: 1.35,
              ),
            ),
            SizedBox(height: AppDs.space4.v),
            Wrap(
              spacing: 8.h,
              runSpacing: 8.v,
              children: [
                for (final reason in kAiContentReportReasons)
                  ChoiceChip(
                    label: Text(reason.labelKey.tr),
                    selected: _reason == reason.id,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _reason = reason.id),
                    selectedColor: AiStudioChrome.accent.withValues(alpha: 0.28),
                    labelStyle: TextStyle(
                      color: _reason == reason.id
                          ? AiStudioChrome.accent
                          : AppDs.textOnDarkPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.fSize,
                    ),
                    side: BorderSide(
                      color: _reason == reason.id
                          ? AiStudioChrome.accent
                          : AiStudioChrome.hairline,
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.06),
                  ),
              ],
            ),
            SizedBox(height: AppDs.space3.v),
            TextField(
              controller: _detailsCtrl,
              enabled: !_busy,
              minLines: 2,
              maxLines: 4,
              style: const TextStyle(color: AppDs.textOnDarkPrimary),
              decoration: InputDecoration(
                hintText: 'msg_ai_report_details_hint'.tr,
                hintStyle: TextStyle(
                  color: AppDs.textOnDarkSecondary.withValues(alpha: 0.7),
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDs.radiusMd),
                  borderSide: const BorderSide(color: AiStudioChrome.hairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDs.radiusMd),
                  borderSide: const BorderSide(color: AiStudioChrome.hairline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDs.radiusMd),
                  borderSide: const BorderSide(color: AiStudioChrome.accent),
                ),
              ),
            ),
            SizedBox(height: AppDs.space4.v),
            AppPrimaryButton(
              label: _busy ? 'msg_sending'.tr : 'lbl_ai_report_submit'.tr,
              onPressed: _busy ? null : _submit,
              isLoading: _busy,
            ),
          ],
        ),
      ),
    );
  }
}
