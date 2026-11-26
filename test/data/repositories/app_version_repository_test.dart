import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/data/models/app_version_models.dart';
import 'package:musamimuk/data/repositories/app_version_repository.dart';

import '../../helpers/dio_test_helpers.dart';

void main() {
  group('AppPlatformVersionPolicy', () {
    test('requiresForceUpdate when below min build', () {
      const policy = AppPlatformVersionPolicy(
        minBuild: 34,
        latestBuild: 40,
        minVersion: '1.0.11',
        storeUrl: 'https://example.test/store',
      );
      expect(policy.requiresForceUpdate(33), isTrue);
      expect(policy.requiresForceUpdate(34), isFalse);
      expect(policy.requiresForceUpdate(99), isFalse);
    });

    test('minBuild 0 never forces', () {
      const policy = AppPlatformVersionPolicy(
        minBuild: 0,
        latestBuild: 1,
        minVersion: '1.0.0',
        storeUrl: '',
      );
      expect(policy.requiresForceUpdate(0), isFalse);
    });
  });

  group('AppVersionPolicy', () {
    test('fromJson + localizedMessage', () {
      final policy = AppVersionPolicy.fromJson({
        'force_update': true,
        'message': 'Update now',
        'message_ar': 'حدّث الآن',
        'android': {
          'min_build': 10,
          'latest_build': 12,
          'min_version': '1.0.0',
          'store_url': 'https://play.example',
        },
        'ios': {
          'min_build': 8,
          'latest_build': 9,
          'min_version': '1.0.0',
          'store_url': 'https://ios.example',
        },
      });
      expect(policy.forceUpdate, isTrue);
      expect(policy.android.minBuild, 10);
      expect(policy.ios.minBuild, 8);
      expect(policy.localizedMessage(arabic: false), 'Update now');
      expect(policy.localizedMessage(arabic: true), 'حدّث الآن');
    });
  });

  group('AppVersionRepository.fetchPolicy', () {
    test('success envelope', () async {
      final repo = AppVersionRepository(
        dio: dioReturning({
          'success': true,
          'data': {
            'force_update': false,
            'message': 'ok',
            'message_ar': 'حسنا',
            'android': {
              'min_build': 1,
              'latest_build': 2,
              'min_version': '1.0.0',
              'store_url': 'https://a',
            },
            'ios': {
              'min_build': 1,
              'latest_build': 2,
              'min_version': '1.0.0',
              'store_url': 'https://i',
            },
          },
        }),
      );
      final result = await repo.fetchPolicy();
      expect(result, isA<AppVersionSuccess<AppVersionPolicy>>());
      final policy = (result as AppVersionSuccess<AppVersionPolicy>).data;
      expect(policy.forceUpdate, isFalse);
    });

    test('failed envelope', () async {
      final repo = AppVersionRepository(
        dio: dioReturning({
          'success': false,
          'message': 'down',
        }, status: 500),
      );
      final result = await repo.fetchPolicy();
      expect(result, isA<AppVersionFailure<AppVersionPolicy>>());
    });
  });
}
