import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/network/api_client.dart';

void main() {
  test('isTrustedMusamimukUri accepts API host only', () {
    expect(
      isTrustedMusamimukUri(Uri.parse('${baseUrl}user/login')),
      isTrue,
    );
    expect(
      isTrustedMusamimukUri(Uri.parse('https://evil.example/api/v1/user/login')),
      isFalse,
    );
    expect(
      isTrustedMusamimukUri(Uri.parse('http://srv1813447.hstgr.cloud/api/v1/x')),
      isFalse,
    );
  });
}
