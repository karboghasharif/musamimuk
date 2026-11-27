import 'dart:io';

import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_utils.dart';

/// Submits in-app AI content reports to the Musamimuk API (Play AI policy).
class AiContentReportService {
  AiContentReportService({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<void> submit({
    required String feature,
    required String reason,
    String? provider,
    String? assetId,
    String? prompt,
    String? outputExcerpt,
    String? details,
  }) async {
    String? appVersion;
    try {
      final info = await PackageInfo.fromPlatform();
      appVersion = '${info.version}+${info.buildNumber}';
    } catch (_) {}

    final response = await _dio.post<Map<String, dynamic>>(
      'ai/content-reports',
      data: <String, dynamic>{
        'feature': feature,
        'reason': reason,
        if (provider != null && provider.isNotEmpty) 'provider': provider,
        if (assetId != null && assetId.isNotEmpty) 'asset_id': assetId,
        if (prompt != null && prompt.trim().isNotEmpty)
          'prompt': prompt.trim(),
        if (outputExcerpt != null && outputExcerpt.trim().isNotEmpty)
          'output_excerpt': outputExcerpt.trim(),
        if (details != null && details.trim().isNotEmpty)
          'details': details.trim(),
        if (appVersion != null) 'app_version': appVersion,
        'platform': Platform.isIOS ? 'ios' : 'android',
      },
    );

    final envelope = response.data;
    if (envelope == null) {
      throw StateError('Empty report response');
    }
    final success = envelope['success'] == true ||
        envelope['status'] == true ||
        envelope['status'] == 'success';
    if (!success && response.statusCode != null && response.statusCode! >= 400) {
      throw StateError(
        apiExtractMessage(envelope) ?? 'Could not submit report.',
      );
    }
  }
}
