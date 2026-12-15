import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Google Sign-In 7 uses one process-wide instance that must be initialized
/// before [authenticate] or [GoogleSignIn.signOut].
class GoogleSignInSession {
  GoogleSignInSession._();

  static const List<String> scopes = <String>['email', 'profile'];

  /// iOS OAuth client for bundle `com.musamimuk.ios.app` (also in
  /// `GoogleService-Info.plist` / `GIDClientID`).
  static const String iosClientId =
      '774036147464-rhdmil3k3g5q1iffoqhuhm831dorrrqi.apps.googleusercontent.com';

  /// Web OAuth client (type 3). Required on Android as [serverClientId] so
  /// `authenticate` can return an `idToken` for `/user/google-login`.
  static const String webServerClientId =
      '774036147464-djoph3huqj8uh3149jqc4qag67b0ooaq.apps.googleusercontent.com';

  static Future<void>? _ready;

  static GoogleSignIn get instance => GoogleSignIn.instance;

  static Future<void> ensureReady() {
    final pending = _ready;
    if (pending != null) return pending;
    final run = GoogleSignIn.instance.initialize(
      clientId: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
          ? iosClientId
          : null,
      serverClientId: webServerClientId,
    );
    _ready = run.catchError((Object error) {
      _ready = null;
      throw error;
    });
    return _ready!;
  }

  static Future<void> signOut() async {
    try {
      await ensureReady();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
