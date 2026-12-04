import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:toastification/toastification.dart';

import '../../localization/app_localization.dart';
import 'app_toast.dart';

/// Photo album used for QR codes, exports, and background-removed images.
const String kMusamimukGalleryAlbum = 'Musamimuk';

String _sanitizeFileStem(String raw) {
  var s = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  if (s.length > 80) s = s.substring(0, 80);
  return s.isEmpty ? 'musami_image' : s;
}

/// Saves [bytes] to the device photo library, shows a location toast, and
/// optionally opens the gallery app.
///
/// Prefer [Gal.putImageBytes] so the MIME/extension follows the PNG/JPEG
/// magic bytes (S09-02 / S13-03). Falls back to a temp file + [Gal.putImage].
Future<bool> saveRasterToGalleryAndOpen(
  BuildContext context, {
  required Uint8List bytes,
  String fileBaseName = 'musami_image',
  bool openGallery = true,
}) async {
  if (bytes.isEmpty) {
    if (context.mounted) {
      showAppToast(
        AppLocalization.translate('msg_export_failed'),
        type: ToastificationType.error,
      );
    }
    return false;
  }

  File? tmp;
  try {
    var allowed = await Gal.hasPermission(toAlbum: true);
    if (!allowed) {
      allowed = await Gal.requestPermission(toAlbum: true);
    }
    if (!allowed) {
      if (context.mounted) {
        showAppToast(
          AppLocalization.translate('msg_save_to_gallery_denied'),
          type: ToastificationType.warning,
        );
      }
      return false;
    }

    final stem = _sanitizeFileStem(fileBaseName);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final name = '${stem}_$stamp';

    try {
      await Gal.putImageBytes(
        bytes,
        album: kMusamimukGalleryAlbum,
        name: name,
      );
    } catch (_) {
      // Fallback: write a temp PNG and save via path API.
      final dir = await getTemporaryDirectory();
      tmp = File('${dir.path}/$name.png');
      await tmp.writeAsBytes(bytes);
      await Gal.putImage(tmp.path, album: kMusamimukGalleryAlbum);
    }

    if (context.mounted) {
      showAppToast(
        AppLocalization.translate('msg_saved_to_gallery_with_location')
            .replaceAll('{album}', kMusamimukGalleryAlbum),
        type: ToastificationType.success,
        autoCloseDuration: const Duration(seconds: 4),
      );
    }

    if (openGallery) {
      try {
        await Gal.open();
      } catch (_) {}
    }
    return true;
  } on GalException catch (e) {
    if (context.mounted) {
      showAppToast(e.toString(), type: ToastificationType.error);
    }
    return false;
  } catch (_) {
    if (context.mounted) {
      showAppToast(
        AppLocalization.translate('msg_export_failed'),
        type: ToastificationType.error,
      );
    }
    return false;
  } finally {
    try {
      if (tmp != null && await tmp.exists()) {
        await tmp.delete();
      }
    } catch (_) {}
  }
}
