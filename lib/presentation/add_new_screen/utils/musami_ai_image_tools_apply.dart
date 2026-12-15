import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/authenticated_image.dart';
import '../../../core/utils/design_state_history.dart';
import '../../../data/models/editor_ai_api_models.dart';
import '../../../data/services/editor_ai/editor_ai_api_service.dart';
import 'musami_layer_raster_utils.dart';

/// Captures PNG/JPEG bytes for the selected image layer (active page).
///
/// Falls back to layer `fileUrl` / export network URL when the widget tree
/// no longer exposes a readable [Image] provider (effects / chrome wrappers).
Future<Uint8List?> musamiCaptureLayerImageBytes(WidgetLayer layer) async {
  final fromWidget =
      await musamiResolveRasterBytesForBackgroundRemoval(layer.widget);
  if (fromWidget != null && fromWidget.isNotEmpty) return fromWidget;

  final metaUrl = layer.meta?['fileUrl']?.toString().trim();
  final exportUrl = layer.exportConfigs.networkUrl?.trim();
  final url = (metaUrl != null && metaUrl.isNotEmpty)
      ? metaUrl
      : (exportUrl != null && exportUrl.isNotEmpty ? exportUrl : null);
  if (url == null || url.isEmpty) return null;

  final cached = await musamiCachedNetworkImageBytes(url);
  if (cached != null && cached.isNotEmpty) return cached;

  final viaProvider = await musamiResolveRasterBytesForBackgroundRemoval(
    Image(image: musamiAuthenticatedNetworkImage(url)),
  );
  if (viaProvider != null && viaProvider.isNotEmpty) return viaProvider;

  // Last resort: authenticated Dio download (S08-07 Online Pic / Logos).
  try {
    final response = await ApiClient().dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: true,
        receiveTimeout: const Duration(seconds: 45),
        headers: musamiAuthenticatedHeadersForUrl(url),
      ),
    );
    final data = response.data;
    if (data == null || data.isEmpty) return null;
    return Uint8List.fromList(data);
  } catch (_) {
    return null;
  }
}

String musamiBytesToBase64(Uint8List bytes) => base64Encode(bytes);

/// Replaces [layer] image content with [bytes], keeping transform/scale.
Future<WidgetLayer?> musamiReplaceWidgetLayerRaster({
  required BuildContext context,
  required ProImageEditorState editor,
  required WidgetLayer layer,
  required Uint8List bytes,
  required double width,
  required double height,
  required WidgetLayer Function(
    WidgetLayer current,
    Map<String, dynamic> meta, {
    List<TuneAdjustmentItem>? tuneAdjustmentItems,
  }) rebuildVisuals,
  List<TuneAdjustmentItem>? tuneItems,
  Widget Function({
    required ImageProvider image,
    required double width,
    required double height,
  })? buildCore,
}) async {
  if (bytes.isEmpty || !context.mounted) return null;
  final provider = MemoryImage(bytes);
  await precacheImage(provider, context);
  if (!context.mounted) return null;

  final meta = Map<String, dynamic>.from(layer.meta ?? {});
  final aspect = height > 0 && width > 0 ? height / width : 1.0;
  meta['musamiAspect'] = aspect;
  meta['musamiImageAspect'] = aspect;

  final core = buildCore != null
      ? buildCore(image: provider, width: width, height: height)
      : SizedBox(
          width: width,
          height: height,
          child: Image(image: provider, fit: BoxFit.contain),
        );

  final preliminary = layer.copyWith(
    widget: core,
    width: width,
    meta: meta,
    // Keep restore source (id/url); never meta-only (blocks widgetRecords).
    exportConfigs: musamiExportConfigsAlignedWithMeta(
      WidgetLayerExportConfigs(
        id: layer.exportConfigs.id,
        networkUrl: layer.exportConfigs.networkUrl,
        assetPath: layer.exportConfigs.assetPath,
        fileUrl: layer.exportConfigs.fileUrl,
      ),
      meta,
    ),
  );
  final updated = rebuildVisuals(
    preliminary,
    meta,
    tuneAdjustmentItems: tuneItems,
  );

  final idx = editor.activeLayers.indexWhere((l) => l.id == layer.id);
  if (idx < 0) return null;
  // Single undo step via replaceLayer history.
  editor.replaceLayer(index: idx, layer: updated);
  editor.layerInteractionManager.selectedLayerId = updated.id;
  editor.setState(() {});
  return updated;
}

Future<EditorAiImageToolResponse> musamiRunUpscale({
  required EditorAiApiService api,
  required Uint8List imageBytes,
  required int scale,
}) {
  return api.upscaleImage(
    EditorAiUpscaleRequest(
      imageBase64: musamiBytesToBase64(imageBytes),
      scale: scale,
      quality: 'high',
    ),
  );
}

Future<EditorAiImageToolResponse> musamiRunInpaint({
  required EditorAiApiService api,
  required Uint8List imageBytes,
  required Uint8List maskBytes,
  required String prompt,
}) {
  return api.inpaintImage(
    EditorAiInpaintRequest(
      imageBase64: musamiBytesToBase64(imageBytes),
      maskBase64: musamiBytesToBase64(maskBytes),
      prompt: prompt,
      quality: 'high',
    ),
  );
}
