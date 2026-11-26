import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/presentation/add_new_screen/bloc/add_new_bloc.dart';
import 'package:musamimuk/presentation/add_new_screen/widgets/musami_app_color_picker.dart';
import 'package:musamimuk/presentation/add_new_screen/widgets/musami_bg_color_overlay.dart';

import '../helpers/widget_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpOverlay(
    WidgetTester tester, {
    required String mode,
    Size surfaceSize = const Size(360, 640),
    Color? selectedBgColor,
  }) async {
    await pumpWithAddNewBloc(
      tester,
      surfaceSize: surfaceSize,
      initialState: AddNewState(
        bgColorToolMode: mode,
        selectedBgColor: selectedBgColor ?? Colors.red,
        showbottomContainer: '4',
      ),
      builder: (bloc) => BlocBuilderProxy(bloc: bloc),
    );
  }

  group('MusamiBgColorOverlay', () {
    testWidgets('wheel mode lays out on short phone without overflow', (
      tester,
    ) async {
      // Matches the runtime overflow case (~502px available content height).
      await pumpOverlay(
        tester,
        mode: 'wheel',
        surfaceSize: const Size(360, 640),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(MusamiBgColorOverlay), findsOneWidget);
      expect(find.byType(MusamiAppColorPickerPanel), findsOneWidget);
      expect(find.byKey(const ValueKey('bg-color-tool-wheel')), findsOneWidget);
      expect(find.text('Wheel'), findsOneWidget);
      expect(find.text('Picker'), findsOneWidget);
    });

    testWidgets('swatch mode lays out without overflow', (tester) async {
      await pumpOverlay(tester, mode: 'swatch');
      expect(tester.takeException(), isNull);
      expect(find.byType(MusamiBgSwatchPaletteContent), findsOneWidget);
    });

    testWidgets('transparency mode shows slider', (tester) async {
      await pumpOverlay(
        tester,
        mode: 'transparency',
        selectedBgColor: Colors.blue.withValues(alpha: 0.5),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.byType(MusamiBgTransparencySliderContent), findsOneWidget);
    });

    testWidgets('recent mode shows color grid', (tester) async {
      await pumpOverlay(tester, mode: 'recent');
      expect(tester.takeException(), isNull);
      expect(find.byType(MusamiBgRecentColorsGridContent), findsOneWidget);
    });

    testWidgets('picker mode shows start button', (tester) async {
      await pumpOverlay(tester, mode: 'picker');
      expect(tester.takeException(), isNull);
      expect(find.byType(MusamiBgScreenColorPickerContent), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets('tapping Wheel tool switches mode via bloc', (tester) async {
      final bloc = await pumpWithAddNewBloc(
        tester,
        initialState: const AddNewState(
          bgColorToolMode: 'swatch',
          selectedBgColor: Colors.green,
        ),
        builder: (bloc) => BlocBuilderProxy(bloc: bloc),
      );

      await tester.tap(find.byKey(const ValueKey('bg-color-tool-wheel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(bloc.state.bgColorToolMode, 'wheel');
      expect(find.byType(MusamiAppColorPickerPanel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('very short viewport still does not overflow in wheel mode', (
      tester,
    ) async {
      await pumpOverlay(
        tester,
        mode: 'wheel',
        surfaceSize: const Size(320, 520),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsWidgets);
    });
  });
}

/// Rebuilds [MusamiBgColorOverlay] from live [AddNewBloc] state.
class BlocBuilderProxy extends StatelessWidget {
  const BlocBuilderProxy({super.key, required this.bloc});
  final AddNewBloc bloc;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddNewBloc, AddNewState>(
      bloc: bloc,
      builder: (context, state) => MusamiBgColorOverlay(state: state),
    );
  }
}
