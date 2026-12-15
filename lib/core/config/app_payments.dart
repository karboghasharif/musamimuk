import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// Master switch for store / wallet / Stripe payment flows.
///
/// iOS builds ship with purchases disabled (App Store review / policy).
/// Android and web keep the existing payment paths.
class AppPayments {
  AppPayments._();

  /// When false, coin buys, subscriptions, Stripe checkout, and payouts
  /// must not start a charge or store sheet.
  static bool get enabled {
    if (kIsWeb) return true;
    if (Platform.isIOS) return false;
    return true;
  }

  static bool get disabled => !enabled;
}
