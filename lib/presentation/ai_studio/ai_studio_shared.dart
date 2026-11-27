import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:toastification/toastification.dart';

import '../../core/app_export.dart';
import '../../core/config/editor_ai_config.dart';
import '../../core/utils/app_toast.dart';
import '../../data/models/editor_ai_api_models.dart';
import '../../data/models/wallet_models.dart';
import '../../data/services/editor_ai/editor_ai_api_service.dart';
import '../../data/services/editor_ai/editor_ai_provider_factory.dart';
import '../../widgets/app_bar/appbar_leading_image.dart';
import '../../widgets/app_bar/appbar_title.dart';
import '../../widgets/app_bar/custom_app_bar.dart';
import '../wallet/bloc/wallet_bloc.dart';
import '../wallet/wallet_cost_guard.dart';

/// Shared chrome for AI Studio tools (brand: dark atelier + yellow accent).
class AiStudioChrome {
  AiStudioChrome._();

  static const Color accent = AppDs.accentYellow;
  static const Color onAccent = AppDs.onAccent;
  static const Color hairline = Color(0x22FFFFFF);

  static PreferredSizeWidget appBar(
    BuildContext context,
    String title, {
    List<Widget>? actions,
  }) {
    return CustomAppBar(
      leading: AppbarLeadingImage(
        imagePath: ImageConstant.imgArrowLeftPrimary,
        onTap: () => Navigator.of(context).pop(),
      ),
      centerTitle: true,
      title: AppbarTitle(text: title),
      actions: actions,
    );
  }

  static Widget poweredByChatGpt(BuildContext context) {
    return poweredBy(EditorAiProviderKind.openAi);
  }

  static Widget poweredBy(EditorAiProviderKind kind) {
    final label = switch (kind) {
      EditorAiProviderKind.openAi => 'lbl_powered_by_chatgpt'.tr,
      EditorAiProviderKind.gemini => 'lbl_powered_by_gemini'.tr,
      EditorAiProviderKind.grok => 'lbl_powered_by_grok'.tr,
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDs.space3.h,
        vertical: AppDs.space1.v + 2,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDs.radiusFull.adaptSize),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 14.adaptSize, color: accent),
          SizedBox(width: 6.h),
          Flexible(
            child: AppText(
              label,
              variant: AppTextVariant.caption,
              color: accent,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  /// Compact top meta row: provider badge + optional picker + coin cost.
  static Widget toolbar({
    required EditorAiProviderKind kind,
    Widget? providerPicker,
    Widget? coinHint,
  }) {
    return Row(
      children: [
        Flexible(child: poweredBy(kind)),
        if (providerPicker != null) ...[
          SizedBox(width: AppDs.space2.h),
          providerPicker,
        ],
        const Spacer(),
        ?coinHint,
      ],
    );
  }

  static Widget sectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: AppDs.textOnDarkSecondary,
        fontSize: 12.fSize,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    );
  }

  /// Horizontal suggestion strip — saves vertical space vs stacked chips.
  static Widget suggestionChips({
    required List<String> suggestions,
    required ValueChanged<String> onTap,
  }) {
    return SizedBox(
      height: 40.v,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: suggestions.length,
        separatorBuilder: (_, _) => SizedBox(width: AppDs.space2.h),
        itemBuilder: (context, index) {
          final tip = suggestions[index];
          return ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 260.h),
            child: Material(
              color: AppDs.atelierInk,
              shape: const StadiumBorder(
                side: BorderSide(color: hairline),
              ),
              child: InkWell(
                onTap: () => onTap(tip),
                customBorder: const StadiumBorder(),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDs.space3.h,
                    vertical: AppDs.space2.v,
                  ),
                  child: Center(
                    child: Text(
                      tip,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppDs.textOnDarkPrimary,
                        fontSize: 12.fSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Large preview / drop zone used by Upscale, Inpaint, Vision.
  static Widget previewStage({
    required Widget child,
    double height = 220,
    VoidCallback? onTap,
  }) {
    final stage = DecoratedBox(
      decoration: BoxDecoration(
        color: AppDs.atelierInk,
        borderRadius: BorderRadius.circular(AppDs.radiusLg.adaptSize),
        border: Border.all(color: hairline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDs.radiusLg.adaptSize),
        child: SizedBox(
          height: height.v,
          width: double.infinity,
          child: child,
        ),
      ),
    );
    if (onTap == null) return stage;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDs.radiusLg.adaptSize),
        child: stage,
      ),
    );
  }

  static Widget emptyPreviewHint({
    required IconData icon,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppDs.space4.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36.adaptSize, color: accent.withValues(alpha: 0.85)),
            SizedBox(height: AppDs.space3.v),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppDs.textOnDarkSecondary,
                fontSize: 13.fSize,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget segmentChoice<T>({
    required T value,
    required List<(T, String)> options,
    required ValueChanged<T> onChanged,
    bool enabled = true,
  }) {
    return Wrap(
      spacing: AppDs.space2.h,
      runSpacing: AppDs.space2.v,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(option.$2),
            selected: value == option.$1,
            onSelected: !enabled
                ? null
                : (_) => onChanged(option.$1),
            selectedColor: accent,
            checkmarkColor: onAccent,
            labelStyle: TextStyle(
              color: value == option.$1 ? onAccent : AppDs.textOnDarkPrimary,
              fontSize: 12.fSize,
              fontWeight: FontWeight.w700,
            ),
            backgroundColor: AppDs.atelierInk,
            side: BorderSide(
              color: value == option.$1 ? accent : hairline,
            ),
          ),
      ],
    );
  }

  static Future<bool> guardOpenAiEditor(BuildContext context) {
    return guardEditor(context, EditorAiProviderKind.openAi);
  }

  static Future<bool> guardEditor(
    BuildContext context,
    EditorAiProviderKind kind,
  ) {
    return ensureCanSpendCoins(
      context: context,
      feature: editorFeatureFor(kind),
    );
  }

  static String editorFeatureFor(EditorAiProviderKind kind) {
    return switch (kind) {
      EditorAiProviderKind.openAi => WalletFeatureCost.aiOpenaiEditor,
      EditorAiProviderKind.gemini => WalletFeatureCost.aiGeminiEditor,
      EditorAiProviderKind.grok => WalletFeatureCost.aiGrokEditor,
    };
  }

  static Future<String> sendStudioChat({
    required EditorAiApiService api,
    required EditorAiProviderKind kind,
    required List<AiMessage> messages,
  }) async {
    final request = OpenAiEditorRequest(messages: messages);
    switch (kind) {
      case EditorAiProviderKind.openAi:
        return (await api.sendOpenAiEditor(request)).content;
      case EditorAiProviderKind.grok:
        return (await api.sendGrokEditor(request)).content;
      case EditorAiProviderKind.gemini:
        final response = await api.sendGemini(
          GeminiEditorRequest(
            contents: [
              {
                'role': 'user',
                'parts': [
                  {
                    'text': messages
                        .map((message) => '${message.role}: ${message.content}')
                        .join('\n\n'),
                  },
                ],
              },
            ],
            generationConfig: const {
              'responseMimeType': 'text/plain',
              'temperature': 0.4,
            },
          ),
        );
        return response.content;
    }
  }

  static Future<bool> guardOpenAiImages(BuildContext context) {
    return ensureCanSpendCoins(
      context: context,
      feature: WalletFeatureCost.aiOpenaiImages,
    );
  }

  static void applyWallet(BuildContext context, EditorAiApiService api) {
    if (!context.mounted) return;
    final bloc = context.read<WalletBloc>();
    final wallet = api.lastWalletFromResponse;
    if (wallet != null) {
      bloc.add(WalletApplyServerBalanceEvent(wallet));
    }
    // Always refresh so Home / AI Studio badges stay in sync when the AI
    // response omits a nested wallet snapshot.
    bloc.add(const WalletRefreshEvent());
  }

  static String friendlyAiError(Object error) {
    if (error is EditorAiApiException) {
      if (error.insufficientCoins) {
        return 'msg_insufficient_coins'.tr;
      }
      if (error.requiresSignIn) {
        return 'msg_sign_in_required'.tr;
      }
      return error.message;
    }
    return 'msg_ai_request_failed'.tr;
  }

  static void toastAiError(Object error) {
    showAppToast(friendlyAiError(error), type: ToastificationType.error);
  }
}

/// Compact ChatGPT / Gemini / Grok switcher. Hides Grok when `grok_enabled` is false.
class AiStudioProviderPicker extends StatelessWidget {
  const AiStudioProviderPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.includeGemini = true,
  });

  final EditorAiProviderKind value;
  final ValueChanged<EditorAiProviderKind> onChanged;
  final bool includeGemini;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletBloc, WalletState>(
      buildWhen: (previous, next) => previous.grokEnabled != next.grokEnabled,
      builder: (context, state) {
        final kinds = EditorAiProviderFactory.visibleProviders(
          grokEnabled: state.grokEnabled,
          includeGemini: includeGemini,
        );
        if (kinds.length < 2) {
          return const SizedBox.shrink();
        }
        final selected = kinds.contains(value) ? value : kinds.first;
        if (selected != value) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) onChanged(selected);
          });
        }
        return PopupMenuButton<EditorAiProviderKind>(
          tooltip: 'lbl_ai_provider'.tr,
          initialValue: selected,
          onSelected: onChanged,
          itemBuilder: (_) => [
            for (final kind in kinds)
              PopupMenuItem<EditorAiProviderKind>(
                value: kind,
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: kind == selected
                          ? AiStudioChrome.accent
                          : AppDs.textOnDarkSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(kind.labelKey.tr),
                  ],
                ),
              ),
          ],
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDs.space2.h + 2,
              vertical: 6.v,
            ),
            decoration: BoxDecoration(
              color: AppDs.atelierInk,
              borderRadius: BorderRadius.circular(AppDs.radiusFull),
              border: Border.all(color: AiStudioChrome.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 14.adaptSize,
                  color: AiStudioChrome.accent,
                ),
                SizedBox(width: 6.h),
                Text(
                  selected.labelKey.tr,
                  style: TextStyle(
                    color: AppDs.textOnDarkPrimary,
                    fontSize: 12.fSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  Icons.expand_more_rounded,
                  size: 18.adaptSize,
                  color: AppDs.textOnDarkSecondary,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Compresses a picked image into a ChatGPT vision data URL.
Future<String?> aiStudioImageToDataUrl(XFile file) async {
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty) return null;

  final codec = await ui.instantiateImageCodec(
    bytes,
    targetWidth: 768,
  );
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (byteData == null) return null;

  final encoded = base64Encode(Uint8List.view(byteData.buffer));
  return 'data:image/png;base64,$encoded';
}

class AiStudioPromptField extends StatelessWidget {
  const AiStudioPromptField({
    super.key,
    required this.controller,
    required this.hint,
    this.minLines = 3,
    this.maxLines = 6,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final int minLines;
  final int maxLines;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      style: TextStyle(
        color: AppDs.textOnDarkPrimary,
        fontSize: 15.fSize,
        height: 1.35,
      ),
      textInputAction: TextInputAction.send,
      onSubmitted: (_) => onSubmitted?.call(),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: AppDs.textOnDarkSecondary.withValues(alpha: 0.85),
        ),
        filled: true,
        fillColor: AppDs.atelierInk,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDs.radiusMd.adaptSize),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDs.radiusMd.adaptSize),
          borderSide: const BorderSide(color: AiStudioChrome.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDs.radiusMd.adaptSize),
          borderSide: const BorderSide(
            color: AiStudioChrome.accent,
            width: 1.4,
          ),
        ),
        contentPadding: EdgeInsets.all(AppDs.space4.h),
      ),
    );
  }
}
