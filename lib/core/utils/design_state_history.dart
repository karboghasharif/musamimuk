import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import '../network/authenticated_image.dart';
import '../../data/models/musami_document.dart';
import '../../data/services/design_pack_catalog.dart';
import '../../presentation/add_new_screen/utils/musami_curved_text_meta.dart';
import '../../presentation/add_new_screen/utils/musami_design_pack_border_frame.dart';
import '../../presentation/add_new_screen/utils/musami_design_pack_widgets.dart';
import '../../presentation/add_new_screen/widgets/musami_curved_text_layer.dart';

/// Layer kind for animated (Lottie JSON) online assets, e.g. Lordicon icons.
///
/// Needed so imported designs rebuild them with a Lottie player instead of an
/// [Image], which cannot decode the JSON source.
const String kMusamiLottieLayerKind = 'online_asset_lottie';

/// Layer kind for SVG icons (Iconify). Restored via [SvgPicture.network].
const String kMusamiSvgLayerKind = 'online_asset_svg';

/// Large but finite max size for layer [BoxConstraints].
///
/// Unbounded `maxWidth`/`maxHeight` (`double.infinity`) cannot be JSON-encoded
/// by [ExportStateHistory.toJson] (pro_image_editor roundSmart keeps Infinity).
const double kMusamiLayerConstraintMax = 100000;

/// Default min/max constraints for gallery / sticker [WidgetLayer]s.
const BoxConstraints kMusamiWidgetLayerBoxConstraints = BoxConstraints(
  minWidth: 48,
  minHeight: 48,
  maxWidth: kMusamiLayerConstraintMax,
  maxHeight: kMusamiLayerConstraintMax,
);

/// Fallback scale when canvas size is unknown (legacy 20% of intrinsic size).
const double kMusamiAssetLayerDefaultScale = 0.2;

/// Newly inserted images fit inside this fraction of the canvas (contain).
const double kMusamiInsertedImageCanvasFraction = 1 / 3;

bool _musamiSizeUsable(Size size) {
  return !size.isEmpty &&
      size != Size.infinite &&
      size.width.isFinite &&
      size.height.isFinite &&
      size.width > 0 &&
      size.height > 0;
}

/// Canvas size in layer coordinates (rendered paper, then editor body).
Size musamiEditorCanvasSize(ProImageEditorState? editor, {Size? fallback}) {
  final rendered = editor?.sizesManager.decodedImageSize;
  if (rendered != null && _musamiSizeUsable(rendered)) return rendered;

  final body = editor?.sizesManager.bodySize;
  if (body != null && _musamiSizeUsable(body)) return body;

  return fallback ?? const Size(400, 800);
}

/// Scale so [intrinsic] fits inside [fraction] of [canvas], keeping aspect.
double musamiInsertedImageScale({
  required Size intrinsic,
  required Size canvas,
  double fraction = kMusamiInsertedImageCanvasFraction,
}) {
  final iw = intrinsic.width <= 0 ? 1.0 : intrinsic.width;
  final ih = intrinsic.height <= 0 ? 1.0 : intrinsic.height;
  final cw = !canvas.width.isFinite || canvas.width <= 0 ? 1.0 : canvas.width;
  final ch = !canvas.height.isFinite || canvas.height <= 0 ? 1.0 : canvas.height;
  final scale = math.min((cw * fraction) / iw, (ch * fraction) / ih);
  if (!scale.isFinite || scale <= 0) return kMusamiAssetLayerDefaultScale;
  return scale;
}

/// Export settings aligned with [pro_image_editor] import/export examples.
const ExportEditorConfigs musamiDesignExportConfigs = ExportEditorConfigs(
  historySpan: ExportHistorySpan.current,
  enableMinify: true,
  maxDecimalPlaces: 3,
);

/// Page solid / transparent background stored in PIE history `meta`.
///
/// The paper colour lives in app state ([selectedBgColor]), not in layer lists,
/// so redesign must read/write these keys or the page reopens white.
const String kMusamiPageBgArgbMetaKey = 'musamiPageBgArgb';
const String kMusamiPageBgTransparentMetaKey = 'musamiPageBgTransparent';

/// Marks [Layer.meta] when `widgetRecords` store bare source pixels.
///
/// Older saves baked tint/border into the raster; re-applying compose on those
/// would double the colour. New exports set this so import restores visuals
/// from meta once.
const String kMusamiVisualsSeparateMetaKey = 'musamiVisualsSeparate';

/// Builds history-level meta for the current page chrome (BG colour).
Map<String, dynamic> musamiPageChromeMeta({
  required Color? bgColor,
  required bool isTransparent,
}) {
  final color = bgColor ?? Colors.white;
  return <String, dynamic>{
    kMusamiPageBgArgbMetaKey: color.toARGB32(),
    kMusamiPageBgTransparentMetaKey: isTransparent || color.a <= 0.001,
  };
}

/// Reads page chrome from PIE history / [StateManager.activeMeta].
({Color? color, bool transparent}) musamiPageChromeFromHistoryMeta(
  Map<String, dynamic>? meta,
) {
  if (meta == null || meta.isEmpty) {
    return (color: null, transparent: false);
  }
  final transparent = meta[kMusamiPageBgTransparentMetaKey] == true;
  final raw = meta[kMusamiPageBgArgbMetaKey];
  final color = raw is num ? Color(raw.toInt()) : null;
  return (color: color, transparent: transparent);
}

/// Optional prep so `widgetRecords` capture bare pixels (no tint/border bake).
typedef MusamiWidgetCapturePrep = Widget Function(Widget composed);

/// Whether [configs] can restore a widget without rasterizing it (id / url /
/// asset / file). Meta alone does **not** count — PIE treats meta-only
/// [WidgetLayerExportConfigs.hasParameter] as "already exportable" and skips
/// `widgetRecords`, so redesign reopens an empty [SizedBox].
bool musamiExportConfigsHasRestoreSource(WidgetLayerExportConfigs configs) {
  return configs.id != null ||
      configs.networkUrl != null ||
      configs.assetPath != null ||
      configs.fileUrl != null;
}

/// Keeps [meta] on export configs only when a restore source already exists.
///
/// Gallery / memory / cropped layers have no network url — they must be
/// captured into `widgetRecords`. Syncing meta into empty export configs
/// previously blocked that capture and dropped those layers on redesign.
WidgetLayerExportConfigs musamiExportConfigsAlignedWithMeta(
  WidgetLayerExportConfigs current,
  Map<String, dynamic> meta,
) {
  if (!musamiExportConfigsHasRestoreSource(current)) {
    return const WidgetLayerExportConfigs();
  }
  return current.copyWith(meta: Map<String, dynamic>.from(meta));
}

/// Import settings for redesign — replaces editor history.
///
/// [recalculateSizeAndPosition] stays **false**: PIE would multiply every
/// layer's [Layer.scale] / offset by
/// `decodedImageSize / lastRenderedImgSize`. On redesign that ratio is often
/// wrong (import decode can see a different fitted paper size than the save
/// session — full screen vs body, chrome height, etc.), so stickers like a
/// moustache reopen much larger or smaller than designed. We always reopen at
/// the saved canvas pixel size; InteractiveViewer handles device fit.
ImportEditorConfigs musamiDesignImportConfigs() {
  return ImportEditorConfigs(
    mergeMode: ImportEditorMergeMode.replace,
    recalculateSizeAndPosition: false,
    enableInitialEmptyState: true,
    widgetLoader: musamiDesignWidgetLoader,
  );
}

/// Restores custom widget layers referenced by [WidgetLayerExportConfigs.id].
///
/// Network/asset layers are restored automatically via [WidgetLayerExportConfigs]
/// (`networkUrl`, `assetPath`, `fileUrl`). Layers without export configs are
/// restored from exported `widgetRecords` (raster snapshots).
Widget musamiDesignWidgetLoader(String id, {Map<String, dynamic>? meta}) {
  if (id.startsWith('musami-ai-icon:')) {
    final name = meta?['icon']?.toString() ?? id.split(':').last;
    final color = Color((meta?['color'] as num?)?.toInt() ?? 0xFF006F73);
    final backgroundColor = Color(
      (meta?['backgroundColor'] as num?)?.toInt() ?? 0xFFFFFFFF,
    );
    return buildEditorAiIconWidget(
      name: name,
      color: color,
      backgroundColor: backgroundColor,
      width: 100,
      height: 100,
    );
  }

  final kind = meta?['musamiLayerKind']?.toString();
  if (id.startsWith(kMusamiCurvedTextIdPrefix) ||
      musamiMetaIsCurvedText(meta)) {
    return MusamiCurvedTextLayer.fromMeta(meta);
  }

  if (id.startsWith(kMusamiDesignPackIdPrefix) ||
      musamiIsDesignPackLayerKind(kind)) {
    // Full-canvas border frames restore as the composite frame widget.
    if (kind == 'design_pack_border' && musamiMetaIsCanvasBorderFrame(meta)) {
      return MusamiDesignPackBorderFrame.fromMeta(meta);
    }
    final packPath = DesignPackCatalog.resolveAssetPath(
      meta?['assetPath']?.toString(),
    );
    if (packPath != null) {
      final isSvg = packPath.toLowerCase().endsWith('.svg');
      // Bare SVG/PNG — layer tint/shadow/tune re-applied via meta on import.
      return musamiDesignPackWidget(
        assetPath: packPath,
        isSvg: isSvg,
        width: 100,
        height: 100,
      );
    }
  }

  final url =
      meta?['fileUrl']?.toString() ??
      meta?['file_url']?.toString() ??
      meta?['url']?.toString() ??
      meta?['networkUrl']?.toString() ??
      '';
  if (meta?['musamiLayerKind']?.toString() == kMusamiLottieLayerKind &&
      url.trim().isNotEmpty) {
    return Lottie.network(
      url.trim(),
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Icon(Icons.broken_image, size: 48),
    );
  }
  if (meta?['musamiLayerKind']?.toString() == kMusamiSvgLayerKind &&
      url.trim().isNotEmpty) {
    return SvgPicture.network(
      url.trim(),
      fit: BoxFit.contain,
      placeholderBuilder: (_) => const SizedBox(
        width: 48,
        height: 48,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
    );
  }
  if (url.trim().isNotEmpty) {
    return Image(
      image: musamiAuthenticatedNetworkImage(url.trim()),
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Icon(Icons.broken_image, size: 48),
    );
  }

  if (id.startsWith('musami-ai-asset:')) {
    return Container(
      width: 100,
      height: 100,
      color: Colors.grey.shade300,
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined),
    );
  }

  if (id.startsWith('musami-sticker:')) {
    final parts = id.split(':');
    if (parts.length >= 3) {
      return _MusamiStickerPlaceholder(
        type: parts[1],
        index: int.tryParse(parts[2]) ?? 0,
      );
    }
  }

  return Container(
    width: 100,
    height: 100,
    color: Colors.grey.shade300,
    alignment: Alignment.center,
    child: const Icon(Icons.widgets_outlined),
  );
}

/// Parses Pro Image Editor history JSON for [StateHistoryConfigs.initStateHistory].
///
/// Accepts classic PIE history **or** a Musami multipage envelope
/// (`musamiDocumentVersion`); envelopes import the **active page** only.
ImportStateHistory? musamiTryParseDesignImportHistory(String? rawJson) {
  final pie = musamiExtractPieHistoryJson(rawJson)?.trim();
  if (pie == null || pie.isEmpty) return null;
  try {
    final decoded = jsonDecode(pie);
    if (decoded is! Map && decoded is! List) return null;
    // Reject bare envelopes that somehow lacked page history.
    if (musamiIsDocumentEnvelopeMap(decoded)) return null;
    return ImportStateHistory.fromJson(
      pie,
      configs: musamiDesignImportConfigs(),
    );
  } catch (_) {
    return null;
  }
}

/// Exports the current editor state as JSON for `design_data` / redesign.
///
/// [pageChromeMeta] is merged into the exported history step `meta` (page BG).
/// [prepareWidgetForRasterCapture] should strip compose shells (tint / border /
/// shadow / opacity) so `widgetRecords` store clean source pixels — visuals are
/// reapplied from [Layer.meta] on import. Without that, tint is baked into the
/// PNG and then applied again → wrong colours on redesign.
Future<String?> musamiExportDesignStateHistory(
  ProImageEditorState editor, {
  Map<String, dynamic>? pageChromeMeta,
  MusamiWidgetCapturePrep? prepareWidgetForRasterCapture,
}) async {
  final widgetSnapshots = <WidgetLayer, Widget>{};
  try {
    _sanitizeEditorLayersForExport(editor);
    if (prepareWidgetForRasterCapture != null) {
      for (final layer in editor.activeLayers) {
        if (layer is! WidgetLayer) continue;
        if (musamiExportConfigsHasRestoreSource(layer.exportConfigs)) continue;
        widgetSnapshots[layer] = layer.widget;
        layer.widget = prepareWidgetForRasterCapture(layer.widget);
        final meta = layer.meta == null
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(layer.meta!);
        meta[kMusamiVisualsSeparateMetaKey] = true;
        layer.meta = meta;
      }
    }
    final history = await editor.exportStateHistory(
      configs: musamiDesignExportConfigs,
    );
    final map = await history.toMap();
    if (pageChromeMeta != null && pageChromeMeta.isNotEmpty) {
      musamiInjectPageChromeIntoExportMap(map, pageChromeMeta);
    }
    return jsonEncode(map);
  } catch (_) {
    return null;
  } finally {
    for (final entry in widgetSnapshots.entries) {
      entry.key.widget = entry.value;
    }
  }
}

/// Merges [chrome] into the last history step's `meta` (minified or full keys).
@visibleForTesting
void musamiInjectPageChromeIntoExportMap(
  Map<String, dynamic> map,
  Map<String, dynamic> chrome,
) {
  final minified = map['m'] == true || map['minify'] == true;
  final historyKey = minified ? 'h' : 'history';
  final metaKey = minified ? 'm' : 'meta';
  final history = map[historyKey];
  if (history is! List) {
    map[historyKey] = [
      {metaKey: Map<String, dynamic>.from(chrome)},
    ];
    return;
  }
  if (history.isEmpty) {
    history.add({metaKey: Map<String, dynamic>.from(chrome)});
    return;
  }
  final last = history.last;
  if (last is! Map) return;
  final existing = last[metaKey];
  last[metaKey] = <String, dynamic>{
    if (existing is Map) ...Map<String, dynamic>.from(existing),
    ...chrome,
  };
}

/// Replaces infinite layer constraints so export history can be JSON-encoded.
///
/// Also clears meta-only [WidgetLayer.exportConfigs] so PIE rasterizes those
/// widgets into `widgetRecords` (see [musamiExportConfigsAlignedWithMeta]),
/// and keeps exportConfigs.meta in sync with [Layer.meta] when a restore
/// source exists (tint / tune / border for id- and url-based layers).
void _sanitizeEditorLayersForExport(ProImageEditorState editor) {
  for (final layer in editor.activeLayers) {
    final c = layer.boxConstraints;
    if (c != null && (!c.maxWidth.isFinite || !c.maxHeight.isFinite)) {
      layer.boxConstraints = BoxConstraints(
        minWidth: c.minWidth.isFinite ? c.minWidth : 0,
        minHeight: c.minHeight.isFinite ? c.minHeight : 0,
        maxWidth: c.maxWidth.isFinite ? c.maxWidth : kMusamiLayerConstraintMax,
        maxHeight:
            c.maxHeight.isFinite ? c.maxHeight : kMusamiLayerConstraintMax,
      );
    }
    if (layer is! WidgetLayer) continue;
    final layerMeta = layer.meta;
    if (musamiExportConfigsHasRestoreSource(layer.exportConfigs)) {
      if (layerMeta != null && layerMeta.isNotEmpty) {
        layer.exportConfigs = musamiExportConfigsAlignedWithMeta(
          layer.exportConfigs,
          layerMeta,
        );
      }
      continue;
    }
    if (layer.exportConfigs.hasParameter) {
      // Layer.meta already carries tint/fit/kind for post-import restore.
      layer.exportConfigs = const WidgetLayerExportConfigs();
    }
  }
}

/// Stable export id for built-in sticker layers (see sticker picker).
String musamiStickerExportId(String type, int index) =>
    'musami-sticker:$type:$index';

/// Rebuilds stable AI icon layers during state-history import.
Widget buildEditorAiIconWidget({
  required String name,
  required Color color,
  required Color backgroundColor,
  required double width,
  required double height,
}) {
  final icon = switch (name) {
    'home' => Icons.home_rounded,
    'email' => Icons.email_rounded,
    'user' => Icons.person_rounded,
    'phone' => Icons.phone_rounded,
    'location' => Icons.location_on_rounded,
    'website' => Icons.language_rounded,
    'calendar' => Icons.calendar_month_rounded,
    'star' => Icons.star_rounded,
    'check' => Icons.check_rounded,
    'arrow' => Icons.arrow_forward_rounded,
    _ => Icons.circle,
  };

  return SizedBox(
    width: width,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: FittedBox(
        fit: BoxFit.contain,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, color: color),
        ),
      ),
    ),
  );
}

/// Minimal sticker placeholder used when restoring sticker layers by id.
class _MusamiStickerPlaceholder extends StatelessWidget {
  const _MusamiStickerPlaceholder({required this.type, required this.index});

  final String type;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.emoji_emotions_outlined,
        size: 48,
        color: Colors.primaries[index % Colors.primaries.length],
      ),
    );
  }
}
