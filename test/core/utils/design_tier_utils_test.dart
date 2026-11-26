import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/utils/design_tier_utils.dart';

void main() {
  test('isPremiumDesignTier detects premium variants', () {
    expect(isPremiumDesignTier(null), isFalse);
    expect(isPremiumDesignTier(''), isFalse);
    expect(isPremiumDesignTier('free'), isFalse);
    expect(isPremiumDesignTier('premium'), isTrue);
    expect(isPremiumDesignTier('Premium'), isTrue);
    expect(isPremiumDesignTier('premium_plus'), isTrue);
    expect(isPremiumDesignTier('premium-gold'), isTrue);
  });
}
