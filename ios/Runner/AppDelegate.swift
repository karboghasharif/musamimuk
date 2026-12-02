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
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Returns false when Info.plist still has an empty or unsubstituted key.
  private static func configureGoogleMaps() -> Bool {
    guard let mapsKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
          !mapsKey.isEmpty,
          !mapsKey.contains("$("),
          !mapsKey.hasPrefix("REPLACE") else {
      return false
    }
    GMSServices.provideAPIKey(mapsKey)
    return true
  }
}
