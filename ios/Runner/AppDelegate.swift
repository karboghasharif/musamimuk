import CoreLocation
import Flutter
import GoogleMaps
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// True only after a real key is passed to GMSServices. Creating a map
  /// without this aborts the process inside checkServicePreconditions.
  private var mapsConfigured = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    mapsConfigured = Self.configureGoogleMaps()
    // Required so FCM can present / receive notifications on iOS.
    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    return super.application(app, open: url, options: options)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "musamimuk/maps",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "isConfigured" {
        result(self?.mapsConfigured ?? false)
      } else if call.method == "getApiKey" {
        result(Self.mapsApiKey())
      } else if call.method == "reverseGeocode" {
        Self.reverseGeocode(call: call, result: result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Device geocoder. The Dart Google key is often empty in local runs, so
  /// the delivery field cannot use the HTTP Geocoding API.
  private static func reverseGeocode(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any],
          let lat = args["lat"] as? Double,
          let lng = args["lng"] as? Double else {
      result(nil)
      return
    }
    let location = CLLocation(latitude: lat, longitude: lng)
    CLGeocoder().reverseGeocodeLocation(location) { placemarks, _ in
      let place = placemarks?.first
      let parts = [
        place?.name,
        place?.thoroughfare,
        place?.subLocality,
        place?.locality,
        place?.administrativeArea,
      ]
      var seen = Set<String>()
      let line = parts
        .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty && seen.insert($0).inserted }
        .joined(separator: ", ")
      result(line.isEmpty ? nil : line)
    }
  }

  private static func mapsApiKey() -> String? {
    guard let mapsKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
          !mapsKey.isEmpty,
          !mapsKey.contains("$("),
          !mapsKey.hasPrefix("REPLACE") else {
      return nil
    }
    return mapsKey
  }

  /// Returns false when Info.plist still has an empty or unsubstituted key.
  private static func configureGoogleMaps() -> Bool {
    guard let mapsKey = mapsApiKey() else {
      return false
    }
    GMSServices.provideAPIKey(mapsKey)
    return true
  }
}
