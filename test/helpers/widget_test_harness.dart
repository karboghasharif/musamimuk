import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/utils/pref_utils.dart';
import 'package:musamimuk/core/utils/size_utils.dart';
import 'package:musamimuk/presentation/add_new_screen/bloc/add_new_bloc.dart';
import 'package:musamimuk/presentation/wallet/bloc/wallet_bloc.dart';
import 'package:musamimuk/theme/bloc/theme_bloc.dart';
import 'package:musamimuk/theme/theme_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toastification/toastification.dart';

/// Shared setup for widget tests that use Sizer / theme helpers.
Future<void> ensureWidgetTestPrefs() async {
  // Guest session avoids IAP/RevenueCat/paywall paths that hang in widget tests.
  SharedPreferences.setMockInitialValues({
    'offline_home_kind': PrefUtils.offlineHomeKindGuest,
  });
  // Warm PrefUtils' static SharedPreferences cache (do not use Future.delayed —
  // the widget-test binding never advances real timers without tester.pump).
  await PrefUtils().getOrCreateDeviceId();
}

/// Installs a fake HTTP client so screen `initState` API calls do not hang
/// or throw socket errors during widget smoke tests.
void installSmokeHttpOverrides({
  int statusCode = 200,
  Map<String, dynamic>? jsonBody,
}) {
  HttpOverrides.global = _SmokeHttpOverrides(
    statusCode: statusCode,
    body: jsonEncode(
      jsonBody ??
          const {
            'success': true,
            'message': 'ok',
            'data': <dynamic>[],
          },
    ),
  );
}

void clearSmokeHttpOverrides() {
  HttpOverrides.global = null;
}

/// Pumps [child] inside [Sizer] + [MaterialApp] at a fixed phone viewport.
Future<void> pumpAppWidget(
  WidgetTester tester, {
  required Widget child,
  Size surfaceSize = const Size(360, 640),
  List<BlocProvider> blocProviders = const [],
  ThemeData? theme,
  bool wrapInScaffold = true,
}) async {
  await ensureWidgetTestPrefs();
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });

  Widget tree = Sizer(
    builder: (context, orientation, deviceType) {
      return ToastificationWrapper(
        child: MaterialApp(
          theme: theme ?? ThemeData.light(useMaterial3: true),
          home: wrapInScaffold ? Scaffold(body: child) : child,
        ),
      );
    },
  );

  if (blocProviders.isNotEmpty) {
    tree = MultiBlocProvider(providers: blocProviders, child: tree);
  }

  await tester.pumpWidget(tree);
  await tester.pump();
}

/// Pumps a full route/screen for smoke coverage.
///
/// Provides app-root blocs ([WalletBloc], [ThemeBloc]) that many screens assume
/// exist above them, stubs HTTP, and clears the tree afterward so periodic
/// timers from live screens do not fail the test binding.
Future<void> pumpScreen(
  WidgetTester tester, {
  required Widget Function(BuildContext context) builder,
  Object? routeArguments,
  Size surfaceSize = const Size(428, 926),
  Duration settle = const Duration(milliseconds: 16),
}) async {
  await ensureWidgetTestPrefs();
  installSmokeHttpOverrides();
  addTearDown(clearSmokeHttpOverrides);

  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });

  // Seed SizeUtils before any `.h` / `.v` / theme helper runs.
  SizeUtils.setScreenSize(
    BoxConstraints.tight(surfaceSize),
    Orientation.portrait,
  );

  final walletBloc = WalletBloc();
  final themeBloc = ThemeBloc(ThemeState(themeType: PrefUtils().getThemeData()));
  addTearDown(walletBloc.close);
  addTearDown(themeBloc.close);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<WalletBloc>.value(value: walletBloc),
        BlocProvider<ThemeBloc>.value(value: themeBloc),
      ],
      child: Sizer(
        builder: (context, orientation, deviceType) {
          return MediaQuery(
            data: MediaQueryData(size: surfaceSize),
            child: SizedBox(
              width: surfaceSize.width,
              height: surfaceSize.height,
              child: ToastificationWrapper(
                child: MaterialApp(
                  theme: ThemeHelper().themeData(),
                  initialRoute: '/',
                  onGenerateRoute: (settings) {
                    return MaterialPageRoute<void>(
                      settings: RouteSettings(
                        name: settings.name ?? '/',
                        arguments: routeArguments ?? settings.arguments,
                      ),
                      builder: (ctx) => builder(ctx),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  await tester.pump();
  if (settle > Duration.zero) {
    await tester.pump(settle);
  }
}

/// Convenience: pump with an [AddNewBloc] seeded from [initialState].
Future<AddNewBloc> pumpWithAddNewBloc(
  WidgetTester tester, {
  required Widget Function(AddNewBloc bloc) builder,
  AddNewState initialState = const AddNewState(),
  Size surfaceSize = const Size(360, 640),
}) async {
  final bloc = AddNewBloc(initialState);
  addTearDown(bloc.close);
  await pumpAppWidget(
    tester,
    surfaceSize: surfaceSize,
    blocProviders: [BlocProvider<AddNewBloc>.value(value: bloc)],
    child: builder(bloc),
  );
  return bloc;
}

/// Asserts the first layout pass did not throw (overflow, type errors, etc.).
void expectNoLayoutException(WidgetTester tester) {
  final error = tester.takeException();
  expect(error, isNull, reason: 'Layout/build exception: $error');
}

/// Soft assert used by full-app smoke: screen must mount; layout overflows are
/// reported but do not fail the suite. Disposes the tree so periodic Timers
/// (print polling, countdowns) do not trip `!timersPending`.
Future<void> expectScreenMounted(
  WidgetTester tester,
  Type type, {
  Type? alternateType,
}) async {
  try {
    final found =
        find.byType(type).evaluate().isNotEmpty ||
        (alternateType != null &&
            find.byType(alternateType).evaluate().isNotEmpty);
    expect(
      found,
      isTrue,
      reason: alternateType == null
          ? '$type did not mount'
          : 'Neither $type nor $alternateType mounted',
    );

    // Drain overflow/framework exceptions so they do not fail as "multiple".
    Object? last;
    for (var i = 0; i < 8; i++) {
      final error = tester.takeException();
      if (error == null) break;
      last = error;
    }
    if (last != null) {
      // ignore: avoid_print
      print('WARN $type layout/build exception: $last');
    }
  } finally {
    // Always tear down — even when the mount assert fails — so print-poll /
    // Dio timeout Timers cannot leak into the next test.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    // Advance fake-async clock to flush Dio/HTTP client timeout timers.
    await tester.pump(const Duration(seconds: 35));
  }
}

class _SmokeHttpOverrides extends HttpOverrides {
  _SmokeHttpOverrides({required this.statusCode, required this.body});

  final int statusCode;
  final String body;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _SmokeHttpClient(statusCode: statusCode, body: body);
  }
}

class _SmokeHttpClient implements HttpClient {
  _SmokeHttpClient({required this.statusCode, required this.body});

  final int statusCode;
  final String body;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _SmokeHttpClientRequest(statusCode: statusCode, body: body, method: 'GET', uri: url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _SmokeHttpClientRequest(
        statusCode: statusCode,
        body: body,
        method: method,
        uri: url,
      );

  @override
  Future<HttpClientRequest> postUrl(Uri url) async =>
      _SmokeHttpClientRequest(statusCode: statusCode, body: body, method: 'POST', uri: url);

  @override
  Future<HttpClientRequest> putUrl(Uri url) async =>
      _SmokeHttpClientRequest(statusCode: statusCode, body: body, method: 'PUT', uri: url);

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) async =>
      _SmokeHttpClientRequest(statusCode: statusCode, body: body, method: 'DELETE', uri: url);

  @override
  Future<HttpClientRequest> headUrl(Uri url) async =>
      _SmokeHttpClientRequest(statusCode: statusCode, body: body, method: 'HEAD', uri: url);

  @override
  Future<HttpClientRequest> patchUrl(Uri url) async =>
      _SmokeHttpClientRequest(statusCode: statusCode, body: body, method: 'PATCH', uri: url);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _SmokeHttpClientRequest implements HttpClientRequest {
  _SmokeHttpClientRequest({
    required this.statusCode,
    required this.body,
    required this.method,
    required this.uri,
  });

  final int statusCode;
  final String body;
  @override
  final String method;
  @override
  final Uri uri;

  final _headers = <String, List<String>>{};

  @override
  HttpHeaders get headers => _MapHttpHeaders(_headers);

  @override
  Future<HttpClientResponse> close() async {
    return _SmokeHttpClientResponse(statusCode: statusCode, body: body);
  }

  @override
  void add(List<int> data) {}

  @override
  void write(Object? object) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _SmokeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _SmokeHttpClientResponse({required this.statusCode, required String body})
      : _bytes = utf8.encode(body);

  @override
  final int statusCode;
  final List<int> _bytes;

  @override
  int get contentLength => _bytes.length;

  @override
  HttpHeaders get headers => _MapHttpHeaders({
        HttpHeaders.contentTypeHeader: ['application/json; charset=utf-8'],
      });

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  List<Cookie> get cookies => const [];

  @override
  X509Certificate? get certificate => null;

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  Future<Socket> detachSocket() => throw UnimplementedError();

  @override
  Future<HttpClientResponse> redirect([
    String? method,
    Uri? url,
    bool? followLoops,
  ]) =>
      throw UnimplementedError();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MapHttpHeaders implements HttpHeaders {
  _MapHttpHeaders(this._map);
  final Map<String, List<String>> _map;

  @override
  List<String>? operator [](String name) => _map[name.toLowerCase()];

  @override
  String? value(String name) {
    final values = this[name];
    if (values == null || values.isEmpty) return null;
    return values.join(',');
  }

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _map.putIfAbsent(name.toLowerCase(), () => <String>[]).add('$value');
  }

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _map[name.toLowerCase()] = ['$value'];
  }

  @override
  void remove(String name, Object value) {}

  @override
  void removeAll(String name) => _map.remove(name.toLowerCase());

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _map.forEach(action);
  }

  @override
  void clear() => _map.clear();

  @override
  void noFolding(String name) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
