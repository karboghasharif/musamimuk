import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Google Maps / Places / Geocoding key used from Dart (search + reverse geocode).
///
/// Pass at build time: `--dart-define=GOOGLE_MAPS_API_KEY=…`
/// Native Android/iOS SDKs still read their own key from local.properties / xcconfig.
abstract final class GoogleMapsConfig {
  static const String apiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

  static const MethodChannel _mapsChannel = MethodChannel('musamimuk/maps');

  static String? _nativeKey;
  static Future<String>? _nativeKeyLoad;

  /// Dart-define key, or the native Maps key already in the Android/iOS build.
  static Future<String> resolveApiKey() {
    if (apiKey.isNotEmpty) return Future.value(apiKey);
    final cached = _nativeKey;
    if (cached != null) return Future.value(cached);
    final pending = _nativeKeyLoad;
    if (pending != null) return pending;
    final run = _loadNativeKey();
    _nativeKeyLoad = run;
    return run;
  }

  static Future<String> _loadNativeKey() async {
    if (kIsWeb) {
      _nativeKey = '';
      return '';
    }
    try {
      final key = await _mapsChannel.invokeMethod<String>('getApiKey');
      final trimmed = key?.trim() ?? '';
      _nativeKey = trimmed.contains('\$(') ? '' : trimmed;
    } catch (_) {
      _nativeKey = '';
    }
    return _nativeKey!;
  }

  /// iOS kills the app if a GoogleMap platform view is created before
  /// GMSServices.provideAPIKey. Ask the native side before building one.
  /// Street address for a map pin, using the phone's geocoder.
  static Future<String?> reverseGeocode(double lat, double lng) async {
    if (kIsWeb) return null;
    try {
      final line = await _mapsChannel.invokeMethod<String>(
        'reverseGeocode',
        <String, double>{'lat': lat, 'lng': lng},
      );
      final trimmed = line?.trim() ?? '';
      return trimmed.isEmpty ? null : trimmed;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> canShowNativeMap() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return true;
    try {
      return await _mapsChannel.invokeMethod<bool>('isConfigured') ?? false;
    } catch (_) {
      return false;
    }
  }
}
