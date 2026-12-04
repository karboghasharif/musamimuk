import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_export.dart';
import 'app_deep_link.dart';
import 'app_link_config.dart';

/// Listens for App Links / custom-scheme URIs and routes inside the app.
class AppDeepLinkService {
  AppDeepLinkService._();

  static final AppDeepLinkService instance = AppDeepLinkService._();

  final AppLinks _appLinks = AppLinks();
  final AppDeepLinkParser _parser = const AppDeepLinkParser();

  StreamSubscription<Uri>? _subscription;
  Uri? _pendingUri;
  bool _ready = false;
  bool _handling = false;

  /// Call once during app startup (before [runApp] is fine).
  Future<void> init() async {
    if (_subscription != null) return;
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) {
        if (_ready) {
          unawaited(handleUri(initial));
        } else {
          _pendingUri = initial;
        }
      }
    } catch (e) {
      if (kDebugMode) Logger.log('Deep link initial read failed: $e');
    }

    _subscription = _appLinks.uriLinkStream.listen(
      (uri) {
        if (_ready) {
          unawaited(handleUri(uri));
        } else {
          _pendingUri = uri;
        }
      },
      onError: (Object e) {
        if (kDebugMode) Logger.log('Deep link stream error: $e');
      },
    );
  }

  /// Call after splash has navigated to Home or Login.
  void markNavigationReady() {
    _ready = true;
    final pending = _pendingUri;
    _pendingUri = null;
    if (pending != null) {
      unawaited(handleUri(pending));
    }
  }

  Future<void> handleUri(Uri uri) async {
    if (_handling) {
      _pendingUri = uri;
      return;
    }
    final link = _parser.parse(uri);
    if (link == null) {
      if (kDebugMode) Logger.log('Unhandled deep link: $uri');
      return;
    }
    await _navigate(link);
  }

  Future<void> handleLink(AppDeepLink link) => _navigate(link);

  Future<void> _navigate(AppDeepLink link) async {
    _handling = true;
    try {
      if (link.target == AppDeepLinkTarget.playStore) {
        await _openPlayStore();
        return;
      }

      if (link.target == AppDeepLinkTarget.referralInvite) {
        await _handleReferralInvite(link);
        return;
      }

      final route = link.routeName;
      final args = link.arguments;

      // Protected destinations wait for login, then resume.
      if (SessionManager.protectedRoutes.contains(route) &&
          !SessionManager.instance.canAccessRoute(route)) {
        SessionManager.instance.setPendingNavigation(route, arguments: args);
        if (!SessionManager.instance.isOnAuthScreen()) {
          SessionManager.instance.requireAuthenticated(
            routeName: route,
            arguments: args,
          );
        }
        return;
      }

      await _pushWhenNavigatorReady(route, args);
    } finally {
      _handling = false;
      final queued = _pendingUri;
      _pendingUri = null;
      if (queued != null) {
        unawaited(handleUri(queued));
      }
    }
  }

  Future<void> _pushWhenNavigatorReady(String route, dynamic args) async {
    var attempts = 0;

    Future<void> attempt() async {
      final nav = NavigatorService.navigatorKey.currentState;
      if (nav == null) {
        if (attempts++ > 40) {
          if (kDebugMode) {
            Logger.log('Deep link nav never ready for $route');
          }
          return;
        }
        SchedulerBinding.instance.addPostFrameCallback((_) {
          unawaited(attempt());
        });
        return;
      }

      // Wait until the current frame tree is idle — navigating mid-build
      // caused `_elements.contains(element)` crashes on cold start (DL-01).
      await SchedulerBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 120));
      final readyNav = NavigatorService.navigatorKey.currentState;
      if (readyNav == null) return;

      final current = AppRouteObserver.instance.currentRouteName;
      if (current == route) {
        // Already on the destination (e.g. home). Refresh args if needed.
        if (args != null) {
          await NavigatorService.pushReplacementNamed(route, arguments: args);
        }
        return;
      }

      // Warm links often fire while Home (or another screen) is already open.
      // Always push so custom-scheme intents are not silently ignored (S21).
      final pushed = await NavigatorService.pushNamed(route, arguments: args);
      if (pushed == null && kDebugMode) {
        Logger.log('Deep link pushNamed returned null for $route');
      }
    }

    // Let splash / login replace finish first (cold). Warm links also need a
    // brief yield so onNewIntent → setIntent → app_links can settle.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    await attempt();
  }

  Future<void> _openPlayStore() async {
    final uri = Uri.parse(AppLinkConfig.playStoreUrl);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (kDebugMode) Logger.log('Play Store launch failed: $e');
    }
  }

  /// Persist invite code; earnings apply only after a real signup with that code.
  Future<void> _handleReferralInvite(AppDeepLink link) async {
    final code = link.referralCode?.trim().toUpperCase();
    if (code != null && code.isNotEmpty) {
      await PrefUtils().setPendingReferralCode(code);
    }

    final prefs = PrefUtils();
    final isFullAccount =
        prefs.isLoggedIn() && !prefs.isGuestAccount();
    if (isFullAccount) {
      await _pushWhenNavigatorReady(AppRoutes.screen1HomeScreen, null);
      return;
    }

    // Guest or logged-out → register so the pending code can be attributed.
    await _pushWhenNavigatorReady(AppRoutes.screen0RegisterScreen, null);
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
