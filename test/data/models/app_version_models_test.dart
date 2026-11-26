import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/data/models/app_version_models.dart';

void main() {
  test('AppPlatformVersionPolicy.fromJson defaults missing fields', () {
    final p = AppPlatformVersionPolicy.fromJson(const {});
    expect(p.minBuild, 0);
    expect(p.latestBuild, 0);
    expect(p.minVersion, isEmpty);
    expect(p.storeUrl, isEmpty);
  });
}
