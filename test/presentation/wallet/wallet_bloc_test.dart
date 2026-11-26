import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/utils/pref_utils.dart';
import 'package:musamimuk/presentation/wallet/bloc/wallet_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'offline_home_kind': PrefUtils.offlineHomeKindGuest,
    });
    await PrefUtils().getOrCreateDeviceId();
  });

  // Avoid WalletBootstrapEvent here — constructing the real IAP plugin hits
  // missing platform channels under flutter_test.

  blocTest<WalletBloc, WalletState>(
    'WalletResetEvent clears state',
    build: () => WalletBloc(),
    seed: () => const WalletState(bootstrapped: true),
    act: (bloc) => bloc.add(const WalletResetEvent()),
    expect: () => [const WalletState()],
  );

  blocTest<WalletBloc, WalletState>(
    'WalletClearErrorEvent clears errorMessage',
    build: () => WalletBloc(),
    seed: () => const WalletState(errorMessage: 'boom'),
    act: (bloc) => bloc.add(const WalletClearErrorEvent()),
    expect: () => [
      isA<WalletState>().having((s) => s.errorMessage, 'err', isNull),
    ],
  );

  test('coinBalance getter falls back to zero', () {
    expect(const WalletState().coinBalance, 0);
  });
}
