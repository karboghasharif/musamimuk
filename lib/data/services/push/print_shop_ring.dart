import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:musamimuk/core/utils/pref_utils.dart';
import 'package:musamimuk/data/models/print_models.dart';
import 'package:musamimuk/localization/app_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// How long a shop ringtone may keep going, taken from the server cue.
class ShopRingDirector {
  const ShopRingDirector._();

  static List<PrintShopRing> activeCues(
    List<PrintOrder> orders,
    DateTime now,
  ) {
    final cues = <PrintShopRing>[];
    for (final order in orders) {
      final ring = order.shopRing;
      if (ring == null || ring.action != 'start') continue;
      if (order.status != 'quote') continue;
      if (ring.orderId <= 0 || ring.shopId <= 0) continue;
      if (!shouldContinue(ring: ring, now: now, repeatsPlayed: 0)) continue;
      cues.add(ring);
    }
    return cues;
  }

  /// False once the shop has heard [repeatsPlayed] chimes or the window ended.
  static bool shouldContinue({
    required PrintShopRing ring,
    required DateTime now,
    required int repeatsPlayed,
  }) {
    if (repeatsPlayed >= ring.maxRepeats) return false;
    final started = ring.startedAt;
    if (started == null) return false;
    final deadline = started.add(Duration(seconds: ring.maxSeconds));
    return now.isBefore(deadline);
  }
}

/// Repeats a local alert while a print request is waiting on this shop.
///
/// The API decides who is waiting. This player only sounds that decision and
/// stops when the cue disappears, a stop push arrives, or the cap is reached.
class PrintShopRingPlayer {
  PrintShopRingPlayer._();

  static final PrintShopRingPlayer instance = PrintShopRingPlayer._();

  static const String channelId = 'print_shop_ring_v2';
  static const String channelName = 'Print request ring';
  static const String soundResource = 'print_shop_ring';
  static const int clipSeconds = 14;
  static const int _backgroundNotificationId = 879001;
  static const int _offlineSlots = 20;
  static const int _offlineLeadSeconds = 2;
  static const String _silencedKey = 'print_shop_ring_silenced';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final Map<int, _PlayingRing> _playing = {};
  final Map<int, DateTime> _legacyStarted = {};
  final Set<int> _silenced = {};
  AudioPlayer? _tone;
  bool _toneOn = false;
  bool _backgroundHeld = false;
  bool _channelReady = false;
  bool _silenceLoaded = false;
  bool _timeZoneReady = false;

  Future<void> syncOrders(List<PrintOrder> orders) async {
    if (!_canHearShopRings()) {
      await stopAll();
      return;
    }
    await _loadSilence();
    final now = DateTime.now();
    final cues = _cuesFor(orders, now);
    final wanted = cues.map((cue) => cue.orderId).toSet();
    for (final order in orders) {
      if (wanted.contains(order.id)) continue;
      await _cancelOfflineChimes(order.id);
      if (_playing.containsKey(order.id)) {
        await _halt(order.id, remember: false);
      }
    }
    for (final cue in cues) {
      if (_playing.containsKey(cue.orderId)) continue;
      await _start(cue);
    }
  }

  /// FCM / local payload. Start and stop are ignored for guests.
  Future<void> handlePush(Map<String, dynamic> data) async {
    if (!_canHearShopRings()) {
      await stopAll();
      return;
    }
    await _loadSilence();
    final action = data['ring_action']?.toString() ?? '';
    final orderId = int.tryParse(data['ring_order_id']?.toString() ?? '') ?? 0;
    if (orderId <= 0) return;
    if (action == 'stop') {
      await stopOrder(orderId);
      return;
    }
    if (action != 'start' || _silenced.contains(orderId)) return;
    if (_playing.containsKey(orderId)) return;
    final started = DateTime.tryParse(data['ring_started_at']?.toString() ?? '');
    final cue = PrintShopRing(
      action: 'start',
      orderId: orderId,
      shopId: int.tryParse(data['ring_shop_id']?.toString() ?? '') ?? 0,
      orderNumber:
          int.tryParse(data['ring_order_number']?.toString() ?? '') ?? 0,
      intervalSeconds:
          int.tryParse(data['ring_interval_seconds']?.toString() ?? '') ?? 8,
      maxRepeats:
          int.tryParse(data['ring_max_repeats']?.toString() ?? '') ?? 45,
      maxSeconds:
          int.tryParse(data['ring_max_seconds']?.toString() ?? '') ?? 360,
      startedAt: started,
      serverRepeat: data['ring_server_repeat']?.toString() == '1' ||
          data['server_repeat']?.toString() == '1',
    );
    if (!ShopRingDirector.shouldContinue(
      ring: cue,
      now: DateTime.now(),
      repeatsPlayed: 0,
    )) {
      return;
    }
    await _start(cue);
  }

  Future<void> stopOrder(int orderId) => _halt(orderId, remember: true);

  Future<void> stopAll() async {
    final ids = _playing.keys.toList();
    for (final orderId in ids) {
      await _halt(orderId, remember: false);
    }
    await _stopTone();
  }

  /// Orders still waiting on a quote when the server has no ring payload.
  List<PrintShopRing> _cuesFor(List<PrintOrder> orders, DateTime now) {
    final cues = List<PrintShopRing>.from(
      ShopRingDirector.activeCues(orders, now),
    );
    final covered = cues.map((cue) => cue.orderId).toSet();
    for (final order in orders) {
      if (covered.contains(order.id) || _silenced.contains(order.id)) continue;
      if (order.shopRing != null || order.status != 'quote') continue;
      final started = _legacyStarted.putIfAbsent(order.id, () => now);
      final shopId = order.shopId;
      final cue = PrintShopRing(
        action: 'start',
        orderId: order.id,
        shopId: shopId != null && shopId > 0 ? shopId : 1,
        orderNumber: order.number,
        intervalSeconds: clipSeconds,
        maxRepeats: 45,
        maxSeconds: 360,
        startedAt: started,
      );
      if (!ShopRingDirector.shouldContinue(
        ring: cue,
        now: now,
        repeatsPlayed: 0,
      )) {
        continue;
      }
      cues.add(cue);
    }
    return cues;
  }

  Future<void> _halt(int orderId, {required bool remember}) async {
    if (remember) {
      _silenced.add(orderId);
      _legacyStarted.remove(orderId);
      await _persistSilence(orderId);
    }
    final playing = _playing.remove(orderId);
    playing?.timer.cancel();
    await _cancelOfflineChimes(orderId);
    if (_playing.isEmpty) await _stopTone();
    if (!_channelReady && playing == null) return;
    try {
      await _local.cancel(id: _notificationId(orderId));
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring cancel failed: $error');
    }
  }

  Future<void> _loadSilence() async {
    if (_silenceLoaded) return;
    _silenceLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final raw in prefs.getStringList(_silencedKey) ?? const <String>[]) {
        final id = int.tryParse(raw);
        if (id != null && id > 0) _silenced.add(id);
      }
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring silence load failed: $error');
    }
  }

  Future<void> _persistSilence(int orderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList(_silencedKey) ?? <String>[];
      ids.add('$orderId');
      final kept = ids.toSet().toList();
      final trimmed = kept.length > 200
          ? kept.sublist(kept.length - 200)
          : kept;
      await prefs.setStringList(_silencedKey, trimmed);
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring silence save failed: $error');
    }
  }

  bool _canHearShopRings() {
    if (kIsWeb) return false;
    final prefs = PrefUtils();
    return prefs.isLoggedIn() && !prefs.isGuestAccount();
  }

  Future<void> _start(PrintShopRing cue) async {
    final toneOn = await _ensureTone();
    await _ensureChannel();
    await _chime(cue, playSound: !toneOn);
    final playing = _PlayingRing(cue);
    _playing[cue.orderId] = playing;
    final gap = _gapSeconds(cue);
    playing.timer = Timer.periodic(
      Duration(seconds: gap),
      (_) => unawaited(_onTick(cue.orderId)),
    );
    await _armOfflineChimes(cue, playing.repeats);
  }

  Future<void> _onTick(int orderId) async {
    final playing = _playing[orderId];
    if (playing == null) return;
    if (!ShopRingDirector.shouldContinue(
      ring: playing.cue,
      now: DateTime.now(),
      repeatsPlayed: playing.repeats,
    )) {
      await _halt(orderId, remember: true);
      return;
    }
    playing.repeats += 1;
    await _chime(playing.cue, playSound: !_toneOn);
    await _armOfflineChimes(playing.cue, playing.repeats);
  }

  int _gapSeconds(PrintShopRing cue) =>
      math.max(cue.intervalSeconds, clipSeconds).clamp(3, 120);

  void _ensureTimeZone() {
    if (_timeZoneReady) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
    _timeZoneReady = true;
  }

  /// OS alarms keep chiming after the process is killed. While this process
  /// is alive the timer pushes them forward so they do not double the loop.
  Future<void> _armOfflineChimes(PrintShopRing cue, int repeatsPlayed) async {
    if (kIsWeb || cue.serverRepeat) return;
    await _ensureChannel();
    _ensureTimeZone();
    await _cancelOfflineChimes(cue.orderId);
    final gap = _gapSeconds(cue);
    final title = AppLocalization.translate('lbl_print_new_request');
    final number = cue.orderNumber > 0 ? '#${cue.orderNumber}' : '';
    final details = _details(playSound: true);
    final origin = DateTime.now();
    var repeats = repeatsPlayed;
    var delay = gap + _offlineLeadSeconds;
    for (var slot = 0; slot < _offlineSlots; slot++) {
      final when = origin.add(Duration(seconds: delay));
      if (!ShopRingDirector.shouldContinue(
        ring: cue,
        now: when,
        repeatsPlayed: repeats,
      )) {
        break;
      }
      try {
        await _scheduleChime(
          id: _offlineId(cue.orderId, slot),
          title: title,
          body: number,
          when: when,
          details: details,
          payload: 'shop-ring:${cue.orderId}',
        );
      } catch (error) {
        if (kDebugMode) debugPrint('Shop ring schedule failed: $error');
        break;
      }
      repeats += 1;
      delay += gap;
    }
  }

  Future<void> _scheduleChime({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    required NotificationDetails details,
    required String payload,
  }) async {
    final scheduledDate = tz.TZDateTime.from(when.toUtc(), tz.UTC);
    try {
      await _local.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } catch (_) {
      await _local.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    }
  }

  Future<void> _cancelOfflineChimes(int orderId) async {
    if (kIsWeb || orderId <= 0) return;
    for (var slot = 0; slot < _offlineSlots; slot++) {
      try {
        await _local.cancel(id: _offlineId(orderId, slot));
      } catch (error) {
        if (kDebugMode) debugPrint('Shop ring schedule cancel failed: $error');
      }
    }
  }

  int _offlineId(int orderId, int slot) =>
      1100000 + (orderId % 40000) * _offlineSlots + slot;

  Future<void> _ensureChannel() async {
    if (_channelReady || kIsWeb) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _local.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );
    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: 'Repeats until the shop quotes or declines a print request.',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(soundResource),
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );
    _channelReady = true;
  }

  Future<bool> _ensureTone() async {
    if (kIsWeb) return false;
    try {
      final player = _tone ??= AudioPlayer();
      if (_toneOn) {
        await _holdInBackground();
        return true;
      }
      // Playback (not the silent-switch ambient session) so iOS keeps the
      // loop alive after the app leaves the foreground. Android uses an
      // alarm stream plus a foreground service for the same reason.
      await player.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(category: AVAudioSessionCategory.playback),
          android: const AudioContextAndroid(
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
      await player.setPlayerMode(PlayerMode.mediaPlayer);
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(1);
      await player.play(AssetSource('sounds/$soundResource.mp3'));
      _toneOn = true;
      await _holdInBackground();
      return true;
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring tone failed: $error');
      return false;
    }
  }

  Future<void> _holdInBackground() async {
    if (_backgroundHeld || kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) {
      _backgroundHeld = true;
      return;
    }
    try {
      final title = AppLocalization.translate('lbl_print_new_request');
      final androidPlugin = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.startForegroundService(
        id: _backgroundNotificationId,
        title: title,
        body: title,
        notificationDetails: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription:
              'Repeats until the shop quotes or declines a print request.',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          ongoing: true,
          autoCancel: false,
          playSound: false,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          icon: '@mipmap/ic_launcher',
        ),
        foregroundServiceTypes: {
          AndroidServiceForegroundType.foregroundServiceTypeMediaPlayback,
        },
      );
      _backgroundHeld = true;
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring background hold failed: $error');
    }
  }

  Future<void> _releaseBackground() async {
    if (!_backgroundHeld) return;
    _backgroundHeld = false;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final androidPlugin = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.stopForegroundService();
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring background release failed: $error');
    }
  }

  Future<void> _stopTone() async {
    if (!_toneOn && !_backgroundHeld) return;
    _toneOn = false;
    try {
      await _tone?.stop();
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring tone stop failed: $error');
    }
    await _releaseBackground();
  }

  NotificationDetails _details({required bool playSound}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription:
            'Repeats until the shop quotes or declines a print request.',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        playSound: playSound,
        sound: playSound
            ? const RawResourceAndroidNotificationSound(soundResource)
            : null,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: playSound,
        sound: playSound ? '$soundResource.wav' : null,
        interruptionLevel: InterruptionLevel.active,
      ),
    );
  }

  Future<void> _chime(PrintShopRing cue, {required bool playSound}) async {
    final title = AppLocalization.translate('lbl_print_new_request');
    final number = cue.orderNumber > 0 ? '#${cue.orderNumber}' : '';
    try {
      await _local.show(
        id: _notificationId(cue.orderId),
        title: title,
        body: number,
        notificationDetails: _details(playSound: playSound),
        payload: 'shop-ring:${cue.orderId}',
      );
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring chime failed: $error');
    }
  }

  int _notificationId(int orderId) => 880000 + (orderId % 100000);
}

class _PlayingRing {
  _PlayingRing(this.cue);

  final PrintShopRing cue;
  Timer timer = Timer(Duration.zero, () {});
  int repeats = 1;
}
