import 'package:google_sign_in/google_sign_in.dart';

/// Google Sign-In 7 uses one process-wide instance that must be initialized
/// before [authenticate] or [GoogleSignIn.signOut].
class GoogleSignInSession {
  GoogleSignInSession._();

  static const List<String> scopes = <String>['email', 'profile'];

  static Future<void>? _ready;

  static GoogleSignIn get instance => GoogleSignIn.instance;

  static Future<void> ensureReady() {
    final pending = _ready;
    if (pending != null) return pending;
    final run = GoogleSignIn.instance.initialize();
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
