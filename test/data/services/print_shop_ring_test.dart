import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/data/models/print_models.dart';
import 'package:musamimuk/data/services/push/print_shop_ring.dart';

PrintOrder _order({
  required String status,
  PrintShopRing? ring,
}) {
  return PrintOrder(
    id: ring?.orderId ?? 9,
    number: ring?.orderNumber ?? 10500,
    pickupCode: 'M-10500',
    status: status,
    shopRing: ring,
  );
}

PrintShopRing _ring({
  DateTime? startedAt,
  int maxRepeats = 3,
  int maxSeconds = 30,
}) {
  return PrintShopRing(
    action: 'start',
    orderId: 9,
    shopId: 4,
    orderNumber: 10500,
    intervalSeconds: 8,
    maxRepeats: maxRepeats,
    maxSeconds: maxSeconds,
    startedAt: startedAt ?? DateTime.utc(2026, 11, 30, 12),
  );
}

void main() {
  test('a quote order with a start cue is ringing', () {
    final now = DateTime.utc(2026, 11, 30, 12, 0, 5);
    final cues = ShopRingDirector.activeCues(
      [_order(status: 'quote', ring: _ring())],
      now,
    );
    expect(cues, hasLength(1));
    expect(cues.single.shopId, 4);
  });

  test('accepting or leaving quote drops the cue', () {
    final now = DateTime.utc(2026, 11, 30, 12, 0, 5);
    final cues = ShopRingDirector.activeCues(
      [_order(status: 'awaiting_payment', ring: _ring())],
      now,
    );
    expect(cues, isEmpty);
  });

  test('a missing cue and a past deadline do not ring', () {
    final now = DateTime.utc(2026, 11, 30, 12, 1);
    expect(
      ShopRingDirector.activeCues(
        [_order(status: 'quote')],
        now,
      ),
      isEmpty,
    );
    expect(
      ShopRingDirector.shouldContinue(
        ring: _ring(maxSeconds: 30),
        now: now,
        repeatsPlayed: 0,
      ),
      isFalse,
    );
  });

  test('repeats stop at the configured cap', () {
    final ring = _ring(maxRepeats: 3);
    final now = DateTime.utc(2026, 11, 30, 12, 0, 5);
    expect(
      ShopRingDirector.shouldContinue(
        ring: ring,
        now: now,
        repeatsPlayed: 2,
      ),
      isTrue,
    );
    expect(
      ShopRingDirector.shouldContinue(
        ring: ring,
        now: now,
        repeatsPlayed: 3,
      ),
      isFalse,
    );
  });
}
