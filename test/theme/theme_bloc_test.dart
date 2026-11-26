import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/utils/pref_utils.dart';
import 'package:musamimuk/theme/bloc/theme_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'themeData': 'lightCode'});
    await PrefUtils().getOrCreateDeviceId();
  });

  blocTest<ThemeBloc, ThemeState>(
    'ThemeChangeEvent updates themeType',
    build: () => ThemeBloc(const ThemeState(themeType: 'lightCode')),
    act: (bloc) => bloc.add(ThemeChangeEvent(themeType: 'primary')),
    expect: () => [
      isA<ThemeState>().having((s) => s.themeType, 'theme', 'primary'),
    ],
  );
}
