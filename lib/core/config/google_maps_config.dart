import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Google Maps / Places / Geocoding key used from Dart (search + reverse geocode).
///
/// Pass at build time: `--dart-define=GOOGLE_MAPS_API_KEY=…`
/// Native Android/iOS SDKs still read their own key from local.properties / xcconfig.
abstract final class GoogleMapsConfig {
  static const String apiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

  /// Bias autocomplete toward Saudi Arabia for Print KYC.
  static const String country = 'sa';

  static const MethodChannel _mapsChannel = MethodChannel('musamimuk/maps');

  /// iOS kills the app if a GoogleMap platform view is created before
  /// GMSServices.provideAPIKey. Ask the native side before building one.
  static Future<bool> canShowNativeMap() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return true;
    try {
      return await _mapsChannel.invokeMethod<bool>('isConfigured') ?? false;
    } catch (_) {
      return false;
    }
  }
}
