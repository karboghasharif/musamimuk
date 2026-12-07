import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../../core/app_export.dart';
import '../../../core/deeplink/app_deep_link_service.dart';
import '../../../data/repositories/app_version_repository.dart';
import '../../../data/services/push/push_notification_service.dart';
import '../../force_update/force_update_screen.dart';
import '../../print/print_mode_switch.dart';
import '../models/screen_twentythree_model.dart';
part 'screen_twentythree_event.dart';
part 'screen_twentythree_state.dart';

/// A bloc that manages the state of a ScreenTwentythree according to the event that is dispatched to it.
class ScreenTwentythreeBloc
    extends Bloc<ScreenTwentythreeEvent, ScreenTwentythreeState> {
  ScreenTwentythreeBloc(super.initialState) {
    on<ScreenTwentythreeInitialEvent>(_onInitialize);
  }

  String _launchRoute() {
    if (!PrefUtils().isLoggedIn() || PrefUtils().isGuestAccount()) {
      return AppRoutes.screen1HomeScreen;
    }
    return switch (PrefUtils().getWorkMode()) {
      PrefUtils.workModeShop => AppRoutes.printShopHomeScreen,
      PrefUtils.workModeRider => AppRoutes.printRiderHomeScreen,
      _ => AppRoutes.screen1HomeScreen,
    };
  }

  _onInitialize(
    ScreenTwentythreeInitialEvent event,
    Emitter<ScreenTwentythreeState> emit,
  ) async {
    AppVersionGateDecision? gate;
    try {
      gate = await AppVersionRepository()
          .evaluateGate(
            arabic: AppLocalization.activeLanguageCode() == 'ar',
          )
          .timeout(const Duration(seconds: 4));
    } catch (e, st) {
      debugPrint('Version gate skipped: $e\n$st');
    }
    final decision = gate;
    if (decision != null && decision.blocked) {
      await _replaceStack(
        MaterialPageRoute<void>(
          builder: (_) => ForceUpdateScreen(decision: decision),
        ),
      );
      return;
    }

    // Warm shop/rider flags so the mode switcher is ready after cold start.
    if (PrefUtils().isLoggedIn() && !PrefUtils().isGuestAccount()) {
      unawaited(refreshPrintProfileModeCache());
    }

    // A long hold on this logo is what Play records as "app doesn't open".
    await Future.delayed(const Duration(milliseconds: 600));
    final route = (PrefUtils().isLoggedIn() || PrefUtils().hasOfflineHomeAccess())
        ? _launchRoute()
        : AppRoutes.screen0LoginScreen;
    await _openRoute(route);
    // Apply any cold-start / pending App Link after the root screen is ready.
    // Defer past the first settled frame to avoid element-tree assert (DL-01).
    await Future<void>.delayed(const Duration(milliseconds: 250));
    AppDeepLinkService.instance.markNavigationReady();
    unawaited(PushNotificationService.instance.promptForPermission());
  }

  Future<void> _openRoute(String route) async {
    final nav = await _navigator();
    if (nav == null) return;
    await nav.pushNamedAndRemoveUntil(route, (_) => false);
  }

  Future<void> _replaceStack(Route<void> route) async {
    final nav = await _navigator();
    nav?.pushAndRemoveUntil(route, (_) => false);
  }

  Future<NavigatorState?> _navigator() async {
    for (var i = 0; i < 10; i++) {
      final nav = NavigatorService.navigatorKey.currentState;
      if (nav != null) return nav;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return null;
  }
}
