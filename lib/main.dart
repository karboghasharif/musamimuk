import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
// pro_image_editor 14.x TextFields use material_ui MaterialLocalizations (not Flutter's).
import 'package:material_ui/material_ui.dart' as material_ui;
import 'package:musamimuk/presentation/add_new_screen/bloc/add_new_bloc.dart';
import 'package:toastification/toastification.dart';
import 'core/app_export.dart';
import 'core/deeplink/app_deep_link_service.dart';
import 'data/repositories/auth_repository.dart';
import 'data/services/custom_font_library.dart';
import 'data/services/push/push_notification_service.dart';
import 'data/services/revenue_cat/revenue_cat_service.dart';
import 'data/services/user_font_library.dart';
import 'firebase_options.dart';
import 'presentation/guest_upgrade/guest_upgrade_prompt.dart';
import 'presentation/notifications/notification_inbox_controller.dart';
import 'presentation/print/print_open_order_dock.dart';
import 'presentation/print/print_open_orders_sync.dart';
import 'presentation/subscription/push_auth_sync.dart';
import 'presentation/subscription/revenue_cat_auth_sync.dart';
import 'presentation/wallet/bloc/wallet_bloc.dart';
import 'presentation/wallet/wallet_auth_sync.dart';
import 'presentation/wallet/widgets/insufficient_coins_sheet.dart';

const Color _startupBackground = Color(0xFF252A30);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Logger.init(kReleaseMode ? LogMode.live : LogMode.debug);
  // Draw Flutter immediately. Prefs, secure storage, and SDKs used to run
  // before runApp and left Play review devices on the native splash.
  runApp(const AppBootstrap());
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  var _ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: _startupBackground,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    try {
      await PrefUtils().init().timeout(const Duration(seconds: 3));
    } catch (e, st) {
      debugPrint('Pref init skipped: $e\n$st');
    }
    final prefs = PrefUtils();
    try {
      if (!prefs.getRememberSession()) {
        await prefs.clearAuth().timeout(const Duration(seconds: 2));
      }
    } catch (e, st) {
      debugPrint('Auth clear skipped: $e\n$st');
    }

    appLocaleNotifier.syncFromPrefs();
    SessionManager.instance.guestForbiddenHandler = (message) =>
        showGuestUpgradePrompt(message);
    SessionManager.instance.insufficientCoinsHandler = (info) =>
        showInsufficientCoinsSheet(info);
    SessionManager.instance.authClearedHandler = () {
      syncWalletAfterAuth(forceReset: true);
      syncPrintOpenOrdersAfterAuth(forceStop: true);
      NotificationInboxController.instance.stop();
      unawaited(syncRevenueCatAfterAuth(forceAnonymous: true));
    };

    if (!mounted) return;
    setState(() => _ready = true);
    unawaited(_bootServices());
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: ColoredBox(color: _startupBackground),
      );
    }
    return const MyApp();
  }
}

Future<void> _bootServices() async {
  await Future<void>.delayed(const Duration(milliseconds: 300));

  if (!kIsWeb) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 8));
      await PushNotificationService.instance
          .initialize()
          .timeout(const Duration(seconds: 8));
    } catch (e, st) {
      debugPrint('Firebase / FCM init failed: $e\n$st');
    }
  }

  try {
    await AppDeepLinkService.instance
        .init()
        .timeout(const Duration(seconds: 5));
  } catch (e, st) {
    debugPrint('Deep link init failed: $e\n$st');
  }

  final prefs = PrefUtils();
  if (prefs.isLoggedIn() && !prefs.isGuestAccount()) {
    try {
      final sessionRes = await AuthRepository()
          .refreshSession()
          .timeout(const Duration(seconds: 12));
      if (sessionRes is ProfileSuccess) {
        await prefs.setUserSession(sessionRes.user.toJson());
      }
    } catch (e, st) {
      debugPrint('Session refresh skipped: $e\n$st');
    }
  }

  String? rcAppUserId;
  if (prefs.isLoggedIn() && !prefs.isGuestAccount()) {
    final sessionMap = prefs.getUserSession();
    if (sessionMap != null) {
      final id = UserSession.fromJson(sessionMap).id;
      if (id > 0) rcAppUserId = id.toString();
    }
  }
  try {
    await RevenueCatService.instance
        .configure(appUserId: rcAppUserId)
        .timeout(const Duration(seconds: 8));
  } catch (e, st) {
    debugPrint('RevenueCat configure skipped: $e\n$st');
  }
  if (rcAppUserId != null) {
    unawaited(syncRevenueCatAfterAuth());
    unawaited(syncPushTokenAfterAuth());
  }
  syncPrintOpenOrdersAfterAuth();
  if (prefs.isLoggedIn() && !prefs.isGuestAccount()) {
    NotificationInboxController.instance.start();
  }
  if (prefs.isLoggedIn()) {
    unawaited(CustomFontLibrary.instance.ensureLoaded());
  }
  unawaited(UserFontLibrary.instance.ensureLoaded());
}

/// [ListenableBuilder] wraps only [MaterialApp] so locale changes rebuild
/// routes without recreating [BlocProvider] trees above it.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return MultiBlocProvider(
          providers: [
            BlocProvider<AddNewBloc>(
              create: (context) => AddNewBloc(AddNewState()),
            ),
            BlocProvider<WalletBloc>(
              create: (context) =>
                  WalletBloc()..add(const WalletBootstrapEvent()),
            ),
          ],
          child: BlocProvider(
            create: (context) =>
                ThemeBloc(ThemeState(themeType: PrefUtils().getThemeData())),
            child: BlocBuilder<ThemeBloc, ThemeState>(
              builder: (context, state) {
                return ListenableBuilder(
                  listenable: appLocaleNotifier,
                  builder: (context, _) {
                    final code = appLocaleNotifier.languageCode;
                    final Locale? localeOverride =
                        (code == 'ar' || code == 'en') ? Locale(code!) : null;

                    return ToastificationWrapper(
                      config: const ToastificationConfig(
                        alignment: Alignment.bottomCenter,
                      ),
                      child: MaterialApp(
                        key: ValueKey<int>(appLocaleNotifier.localeRevision),
                        theme: theme,
                        title: 'Musamimuk',
                        navigatorKey: NavigatorService.navigatorKey,
                        debugShowCheckedModeBanner: false,
                        localizationsDelegates: const [
                          AppLocalizationDelegate(),
                          // Flutter Material / Cupertino (app chrome, sheets, etc.)
                          GlobalMaterialLocalizations.delegate,
                          GlobalWidgetsLocalizations.delegate,
                          GlobalCupertinoLocalizations.delegate,
                          // material_ui MaterialLocalizations for pro_image_editor
                          // TextField (RoundedBackgroundTextField) — without this,
                          // the text editor shows "No MaterialLocalizations found".
                          material_ui.GlobalMaterialLocalizations.delegate,
                        ],
                        supportedLocales: const [Locale('en'), Locale('ar')],
                        locale: localeOverride,
                        localeListResolutionCallback: localeOverride != null
                            ? null
                            : (locales, supported) =>
                                  AppLocalization.resolveMatchingLocale(
                                    locales,
                                    supported.toList(growable: false),
                                  ),
                        navigatorObservers: [AppRouteObserver.instance],
                        builder: (context, child) {
                          AppLocalization.setMaterialAppBuilderContext(context);
                          return ListenableBuilder(
                            listenable: GlobalLoadingController.instance,
                            builder: (context, _) {
                              final loading =
                                  GlobalLoadingController.instance.isLoading;
                              return AppLoadingOverlay(
                                isLoading: loading,
                                message:
                                    GlobalLoadingController.instance.message,
                                child: PrintOpenOrderHost(
                                  child: child ?? const SizedBox.shrink(),
                                ),
                              );
                            },
                          );
                        },
                        initialRoute: AppRoutes.initialRoute,
                        routes: AppRoutes.routes,
                        // Cold-start deep links (musamimuk://open/…) arrive as the
                        // Flutter initial route. Always boot splash; AppDeepLinkService
                        // routes after markNavigationReady (avoids DL-01 black screen).
                        onGenerateInitialRoutes: (String initialRouteName) {
                          return [
                            MaterialPageRoute<void>(
                              settings: const RouteSettings(
                                name: AppRoutes.initialRoute,
                              ),
                              builder: AppRoutes.routes[AppRoutes.initialRoute]!,
                            ),
                          ];
                        },
                        onUnknownRoute: (settings) {
                          return MaterialPageRoute<void>(
                            settings: const RouteSettings(
                              name: AppRoutes.initialRoute,
                            ),
                            builder: AppRoutes.routes[AppRoutes.initialRoute]!,
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}
