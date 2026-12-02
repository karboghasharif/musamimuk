import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:musamimuk/core/utils/pref_utils.dart';
import 'package:musamimuk/data/models/print_models.dart';
import 'package:musamimuk/localization/app_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  static const String _silencedKey = 'print_shop_ring_silenced';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final Map<int, _PlayingRing> _playing = {};
  final Map<int, DateTime> _legacyStarted = {};
  final Set<int> _silenced = {};
  AudioPlayer? _tone;
  bool _toneOn = false;
  bool _channelReady = false;
  bool _silenceLoaded = false;

  Future<void> syncOrders(List<PrintOrder> orders) async {
    if (!_canHearShopRings()) {
      await stopAll();
      return;
    }
    await _loadSilence();
    final now = DateTime.now();
    final cues = _cuesFor(orders, now);
    final wanted = cues.map((cue) => cue.orderId).toSet();
    for (final orderId in _playing.keys.toList()) {
      if (!wanted.contains(orderId)) {
        await _halt(orderId, remember: false);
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
    final gap = math.max(cue.intervalSeconds, clipSeconds).clamp(3, 120);
    playing.timer = Timer.periodic(
      Duration(seconds: gap),
      (_) => unawaited(_onTick(cue.orderId)),
    );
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
  }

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
      if (_toneOn) return true;
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(1);
      await player.play(AssetSource('sounds/$soundResource.mp3'));
      _toneOn = true;
      return true;
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring tone failed: $error');
      return false;
    }
  }

  Future<void> _stopTone() async {
    if (!_toneOn) return;
    _toneOn = false;
    try {
      await _tone?.stop();
    } catch (error) {
      if (kDebugMode) debugPrint('Shop ring tone stop failed: $error');
    }
  }

  Future<void> _chime(PrintShopRing cue, {required bool playSound}) async {
    final title = AppLocalization.translate('lbl_print_new_request');
    final number = cue.orderNumber > 0 ? '#${cue.orderNumber}' : '';
    try {
      await _local.show(
        id: _notificationId(cue.orderId),
        title: title,
        body: number,
        notificationDetails: NotificationDetails(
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
        ),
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
