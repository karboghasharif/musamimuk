import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/utils/image_constant.dart';
import 'package:musamimuk/data/models/category_item.dart';
import 'package:musamimuk/data/models/contest_countdown.dart';
import 'package:musamimuk/data/models/contest_user_context.dart';
import 'package:musamimuk/data/models/selectionPopupModel/selection_popup_model.dart';
import 'package:musamimuk/presentation/contest/widgets/contest_category_chips.dart';
import 'package:musamimuk/presentation/contest/widgets/contest_countdown_timer.dart';
import 'package:musamimuk/presentation/contest/widgets/contest_primary_action_button.dart';
import 'package:musamimuk/presentation/contest/widgets/contest_section_card.dart';
import 'package:musamimuk/presentation/contest/widgets/contest_status_chip.dart';
import 'package:musamimuk/presentation/select_size_screen/models/size_preset.dart';
import 'package:musamimuk/presentation/select_size_screen/widgets/size_preset_card.dart';
import 'package:musamimuk/presentation/wallet/bloc/wallet_bloc.dart';
import 'package:musamimuk/presentation/wallet/widgets/coin_balance_chip.dart';
import 'package:musamimuk/widgets/app_bar/appbar_leading_image.dart';
import 'package:musamimuk/widgets/app_bar/appbar_title.dart';
import 'package:musamimuk/widgets/app_bar/custom_app_bar.dart';
import 'package:musamimuk/widgets/custom_drop_down.dart';
import 'package:musamimuk/widgets/custom_pin_code_text_field.dart';

import '../helpers/widget_test_harness.dart';

/// Smoke coverage for remaining shared + presentation leaf widgets.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('AppBar pieces build', (tester) async {
    await pumpAppWidget(
      tester,
      wrapInScaffold: false,
      child: Scaffold(
        appBar: CustomAppBar(
          leading: AppbarLeadingImage(
            imagePath: ImageConstant.imgArrowDownPrimary,
            onTap: () {},
          ),
          title: const AppbarTitle(text: 'Title'),
        ),
        body: const SizedBox.shrink(),
      ),
    );
    expect(find.byType(CustomAppBar), findsOneWidget);
    expect(find.byType(AppbarTitle), findsOneWidget);
  });

  testWidgets('CustomDropDown builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: CustomDropDown(
        items: [
          SelectionPopupModel(id: 1, title: 'One'),
        ],
        onChanged: (_) {},
        hintText: 'Pick',
      ),
    );
    expect(find.byType(CustomDropDown), findsOneWidget);
  });

  testWidgets('CustomPinCodeTextField builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: Builder(
        builder: (context) {
          return CustomPinCodeTextField(
            context: context,
            onChanged: (_) {},
          );
        },
      ),
    );
    expect(find.byType(CustomPinCodeTextField), findsOneWidget);
  });

  testWidgets('ContestStatusChip builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: const ContestStatusChip(status: 'active'),
    );
    expect(find.byType(ContestStatusChip), findsOneWidget);
  });

  testWidgets('ContestCategoryChips builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: ContestCategoryChips(
        categories: const [
          CategoryItem(id: 1, type: 'contest', name: 'Art'),
          CategoryItem(id: 2, type: 'contest', name: 'Photo'),
        ],
        selectedCategoryId: 1,
        onSelected: (_) {},
      ),
    );
    expect(find.byType(ContestCategoryChips), findsOneWidget);
  });

  testWidgets('ContestCountdownTimer builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: ContestCountdownTimer(
        countdown: ContestCountdown(remainingSeconds: 3600),
      ),
    );
    expect(find.byType(ContestCountdownTimer), findsOneWidget);
  });

  testWidgets('ContestPrimaryActionButton builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: ContestPrimaryActionButton(
        user: const ContestUserContext(canJoin: true),
        onAction: (_) {},
      ),
    );
    expect(find.byType(ContestPrimaryActionButton), findsOneWidget);
  });

  testWidgets('ContestSectionCard builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: const ContestSectionCard(
        title: 'Section',
        child: Text('Body'),
      ),
    );
    expect(find.text('Section'), findsOneWidget);
    expect(find.text('Body'), findsOneWidget);
  });

  testWidgets('SizePresetCard builds', (tester) async {
    await pumpAppWidget(
      tester,
      child: SizePresetCard(
        preset: const SizePreset(
          name: 'Instagram',
          category: 'Instagram',
          width: 1080,
          height: 1080,
          ratio: '1:1',
        ),
        onTap: () {},
      ),
    );
    expect(find.byType(SizePresetCard), findsOneWidget);
  });

  testWidgets('CoinBalanceChip builds with WalletBloc', (tester) async {
    final wallet = WalletBloc();
    addTearDown(wallet.close);
    await pumpAppWidget(
      tester,
      blocProviders: [BlocProvider<WalletBloc>.value(value: wallet)],
      child: const CoinBalanceChip(),
    );
    expect(find.byType(CoinBalanceChip), findsOneWidget);
  });
}
