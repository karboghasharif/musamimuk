/// Smoke coverage: every active presentation *Screen* builds on a phone viewport.
///
/// Legacy fully-commented screens under presentation/ are intentionally skipped.
/// Network is stubbed via [installSmokeHttpOverrides]; this is layout/smoke coverage,
/// not end-to-end API integration.
library;

import '../helpers/widget_test_harness.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/data/repositories/app_version_repository.dart';
import 'package:musamimuk/presentation/about_us_screen/about_us_screen.dart';
import 'package:musamimuk/presentation/add_new_screen/add_new_screen.dart';
import 'package:musamimuk/presentation/ai_studio/ai_studio_chat_screen.dart';
import 'package:musamimuk/presentation/ai_studio/ai_studio_design_screen.dart';
import 'package:musamimuk/presentation/ai_studio/ai_studio_image_screen.dart';
import 'package:musamimuk/presentation/ai_studio/ai_studio_image_tools_screen.dart';
import 'package:musamimuk/presentation/ai_studio/ai_studio_vision_screen.dart';
import 'package:musamimuk/presentation/background_color_tab_container_screen/screen_9_background_color_tab_container_screen.dart';
import 'package:musamimuk/presentation/complete_profile_screen/complete_profile_screen.dart';
import 'package:musamimuk/presentation/contest/contest_feed_screen.dart';
import 'package:musamimuk/presentation/contest/contest_gallery_screen.dart';
import 'package:musamimuk/presentation/contest/contest_my_submissions_screen.dart';
import 'package:musamimuk/presentation/contest/contest_winners_screen.dart';
import 'package:musamimuk/presentation/favorites/favorites_screen.dart';
import 'package:musamimuk/presentation/force_update/force_update_screen.dart';
import 'package:musamimuk/presentation/forgot_password_screen/forgot_password_screen.dart';
import 'package:musamimuk/presentation/guest_upgrade/guest_upgrade_screen.dart';
import 'package:musamimuk/presentation/home_screen/screen_1_home_screen.dart';
import 'package:musamimuk/presentation/login_screen/screen_0_login_screen.dart';
import 'package:musamimuk/presentation/my_designs_screen/screen_18_my_designs_screen.dart';
import 'package:musamimuk/presentation/new_design_screen/screen_2_new_design_screen.dart';
import 'package:musamimuk/presentation/notifications/notifications_screen.dart';
import 'package:musamimuk/presentation/online_designs_screen/screen_16_online_designs_screen.dart';
import 'package:musamimuk/presentation/open_design/open_design_deep_link_screen.dart';
import 'package:musamimuk/presentation/png_images_screen/screen_6_add_png_images_screen.dart';
import 'package:musamimuk/presentation/print/print_chat_screen.dart';
import 'package:musamimuk/presentation/print/print_chats_screen.dart';
import 'package:musamimuk/presentation/print/print_notices_screen.dart';
import 'package:musamimuk/presentation/print/print_orders_screen.dart';
import 'package:musamimuk/presentation/print/print_settings_screen.dart';
import 'package:musamimuk/presentation/print/print_shop_profile_screen.dart';
import 'package:musamimuk/presentation/print/print_shops_screen.dart';
import 'package:musamimuk/presentation/print/print_tracking_screen.dart';
import 'package:musamimuk/presentation/profile_screen/change_password_screen.dart';
import 'package:musamimuk/presentation/profile_screen/profile_screen.dart';
import 'package:musamimuk/presentation/qr_code_genertaor_screen/enhanced_qr_generator_screen.dart';
import 'package:musamimuk/presentation/qr_code_genertaor_screen/screen_22_qr_code_genertaor_screen.dart';
import 'package:musamimuk/presentation/referral/referral_screen.dart';
import 'package:musamimuk/presentation/register_screen/screen_0_register_screen.dart';
import 'package:musamimuk/presentation/remove_background_screen/background_removal_settings_screen.dart';
import 'package:musamimuk/presentation/remove_background_screen/enhanced_remove_background_screen.dart';
import 'package:musamimuk/presentation/remove_background_screen/screen_19_remove_background_screen.dart';
import 'package:musamimuk/presentation/remove_background_screen1/screen_20_remove_background_screen.dart';
import 'package:musamimuk/presentation/remove_background_screen2/screen_21_remove_background_screen.dart';
import 'package:musamimuk/presentation/resize_paper_screen/screen_7_resize_paper_screen.dart';
import 'package:musamimuk/presentation/screen_contest_screen/screen_contest_screen.dart';
import 'package:musamimuk/presentation/screen_contesttwo_screen/screen_contesttwo_screen.dart';
import 'package:musamimuk/presentation/screen_twentythree_screen/screen_twentythree_screen.dart';
import 'package:musamimuk/presentation/search_bar_screen/screen_17_search_bar_screen.dart';
import 'package:musamimuk/presentation/subcription_screen/screen_1_subcription_screen.dart';
import 'package:musamimuk/presentation/swatch_tab_container_screen/screen_12_swatch_tab_container_screen.dart';
import 'package:musamimuk/presentation/transperant_bg_screen/screen_8_transperant_bg_screen.dart';
import 'package:musamimuk/presentation/wallet/coin_store_screen.dart';
import 'package:musamimuk/presentation/wallet/wallet_transactions_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('All presentation screens smoke', () {
    testWidgets('AboutUsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => AboutUsScreen.builder(context),
      );
      await expectScreenMounted(tester, AboutUsScreen);
    });

    testWidgets('AddNewScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: <String, dynamic>{'height': 800.0, 'width': 600.0},
        builder: (context) => AddNewScreen.builder(context),
      );
      await expectScreenMounted(tester, AddNewScreen);
    });

    testWidgets('AiStudioChatScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => AiStudioChatScreen.builder(context),
      );
      await expectScreenMounted(tester, AiStudioChatScreen);
    });

    testWidgets('AiStudioDesignScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => AiStudioDesignScreen.builder(context),
      );
      await expectScreenMounted(tester, AiStudioDesignScreen);
    });

    testWidgets('AiStudioImageScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => AiStudioImageScreen.builder(context),
      );
      await expectScreenMounted(tester, AiStudioImageScreen);
    });

    testWidgets('AiStudioImageToolsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: AiStudioImageToolMode.upscale,
        builder: (context) => AiStudioImageToolsScreen.builder(context),
      );
      await expectScreenMounted(tester, AiStudioImageToolsScreen);
    });

    testWidgets('AiStudioVisionScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => AiStudioVisionScreen.builder(context),
      );
      await expectScreenMounted(tester, AiStudioVisionScreen);
    });

    testWidgets('Screen9BackgroundColorTabContainerScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen9BackgroundColorTabContainerScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen9BackgroundColorTabContainerScreen);
    });

    testWidgets('CompleteProfileScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => CompleteProfileScreen.builder(context),
      );
      await expectScreenMounted(tester, CompleteProfileScreen);
    });

    testWidgets('ContestFeedScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => ContestFeedScreen.builder(context),
      );
      await expectScreenMounted(tester, ContestFeedScreen);
    });

    testWidgets('ContestGalleryScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: <String, dynamic>{'contestId': 1},
        builder: (context) => ContestGalleryScreen.builder(context),
      );
      await expectScreenMounted(tester, ContestGalleryScreen);
    });

    testWidgets('ContestMySubmissionsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: <String, dynamic>{'contestId': 1},
        builder: (context) => ContestMySubmissionsScreen.builder(context),
      );
      await expectScreenMounted(tester, ContestMySubmissionsScreen);
    });

    testWidgets('ContestWinnersScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: <String, dynamic>{'contestId': 1},
        builder: (context) => ContestWinnersScreen.builder(context),
      );
      await expectScreenMounted(tester, ContestWinnersScreen);
    });

    testWidgets('FavoritesScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => FavoritesScreen.builder(context),
      );
      await expectScreenMounted(tester, FavoritesScreen);
    });

    testWidgets('ForceUpdateScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (_) => const ForceUpdateScreen(
          decision: AppVersionGateDecision(
            blocked: true,
            storeUrl: 'https://example.com/app',
            message: 'Please update',
            currentBuild: 1,
            minBuild: 2,
          ),
        ),
      );
      await expectScreenMounted(tester, ForceUpdateScreen);
    });

    testWidgets('ForgotPasswordScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => ForgotPasswordScreen.builder(context),
      );
      await expectScreenMounted(tester, ForgotPasswordScreen);
    });

    testWidgets('GuestUpgradeScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => GuestUpgradeScreen.builder(context),
      );
      await expectScreenMounted(tester, GuestUpgradeScreen);
    });

    testWidgets('Screen1HomeScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen1HomeScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen1HomeScreen);
    });

    testWidgets('Screen0LoginScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen0LoginScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen0LoginScreen);
    });

    testWidgets('Screen18MyDesignsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen18MyDesignsScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen18MyDesignsScreen);
    });

    testWidgets('Screen2NewDesignScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen2NewDesignScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen2NewDesignScreen);
    });

    testWidgets('NotificationsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => NotificationsScreen.builder(context),
      );
      await expectScreenMounted(tester, NotificationsScreen);
    });

    testWidgets('Screen16OnlineDesignsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen16OnlineDesignsScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen16OnlineDesignsScreen);
    });

    testWidgets('OpenDesignDeepLinkScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: <String, dynamic>{'designId': 1},
        builder: (context) => OpenDesignDeepLinkScreen.builder(context),
      );
      await expectScreenMounted(tester, OpenDesignDeepLinkScreen);
    });

    testWidgets('Screen6AddPngImagesScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen6AddPngImagesScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen6AddPngImagesScreen);
    });

    testWidgets('PrintChatScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => PrintChatScreen.builder(context),
      );
      await expectScreenMounted(tester, PrintChatScreen);
    });

    testWidgets('PrintChatsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => PrintChatsScreen.builder(context),
      );
      await expectScreenMounted(tester, PrintChatsScreen);
    });

    testWidgets('PrintNoticesScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => PrintNoticesScreen.builder(context),
      );
      await expectScreenMounted(tester, PrintNoticesScreen);
    });

    testWidgets('PrintOrdersScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => PrintOrdersScreen.builder(context),
      );
      await expectScreenMounted(tester, PrintOrdersScreen);
    });

    testWidgets('PrintSettingsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: <String, dynamic>{'designId': 1},
        builder: (context) => PrintSettingsScreen.builder(context),
      );
      await expectScreenMounted(tester, PrintSettingsScreen);
    });

    testWidgets('PrintShopProfileScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: <String, dynamic>{'shopId': 1, 'orderId': 1},
        builder: (context) => PrintShopProfileScreen.builder(context),
      );
      await expectScreenMounted(tester, PrintShopProfileScreen);
    });

    testWidgets('PrintShopsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => PrintShopsScreen.builder(context),
      );
      await expectScreenMounted(tester, PrintShopsScreen);
    });

    testWidgets('PrintTrackingScreen builds', (tester) async {
      await pumpScreen(
        tester,
        routeArguments: <String, dynamic>{'orderId': 1},
        builder: (context) => PrintTrackingScreen.builder(context),
      );
      await expectScreenMounted(tester, PrintTrackingScreen);
    });

    testWidgets('ChangePasswordScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => ChangePasswordScreen.builder(context),
      );
      await expectScreenMounted(tester, ChangePasswordScreen);
    });

    testWidgets('ProfileScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => ProfileScreen.builder(context),
      );
      await expectScreenMounted(tester, ProfileScreen);
    });

    testWidgets('EnhancedQrGeneratorScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => EnhancedQrGeneratorScreen.builder(context),
      );
      await expectScreenMounted(tester, EnhancedQrGeneratorScreen);
    });

    testWidgets('Screen22QrCodeGenertaorScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen22QrCodeGenertaorScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen22QrCodeGenertaorScreen);
    });

    testWidgets('ReferralScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => ReferralScreen.builder(context),
      );
      await expectScreenMounted(tester, ReferralScreen);
    });

    testWidgets('Screen0RegisterScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen0RegisterScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen0RegisterScreen);
    });

    testWidgets('BackgroundRemovalSettingsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => BackgroundRemovalSettingsScreen.builder(context),
      );
      await expectScreenMounted(tester, BackgroundRemovalSettingsScreen);
    });

    testWidgets('EnhancedRemoveBackgroundScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => EnhancedRemoveBackgroundScreen.builder(context),
      );
      await expectScreenMounted(tester, EnhancedRemoveBackgroundScreen);
    });

    testWidgets('Screen19RemoveBackgroundScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen19RemoveBackgroundScreen.builder(context),
      );
      // builder returns EnhancedRemoveBackgroundScreen directly
      await expectScreenMounted(
        tester,
        Screen19RemoveBackgroundScreen,
        alternateType: EnhancedRemoveBackgroundScreen,
      );
    });

    testWidgets('Screen20RemoveBackgroundScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen20RemoveBackgroundScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen20RemoveBackgroundScreen);
    });

    testWidgets('Screen21RemoveBackgroundScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen21RemoveBackgroundScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen21RemoveBackgroundScreen);
    });

    testWidgets('Screen7ResizePaperScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen7ResizePaperScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen7ResizePaperScreen);
    });

    testWidgets('ScreenContestScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => ScreenContestScreen.builder(context),
      );
      await expectScreenMounted(tester, ScreenContestScreen);
    });

    testWidgets('ScreenContesttwoScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => ScreenContesttwoScreen.builder(context),
      );
      await expectScreenMounted(tester, ScreenContesttwoScreen);
    });

    testWidgets('ScreenTwentythreeScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => ScreenTwentythreeScreen.builder(context),
      );
      await expectScreenMounted(tester, ScreenTwentythreeScreen);
    });

    testWidgets('Screen17SearchBarScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen17SearchBarScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen17SearchBarScreen);
    });

    testWidgets('Screen1SubcriptionScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen1SubcriptionScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen1SubcriptionScreen);
    });

    testWidgets('Screen12SwatchTabContainerScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen12SwatchTabContainerScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen12SwatchTabContainerScreen);
    });

    testWidgets('Screen8TransperantBgScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => Screen8TransperantBgScreen.builder(context),
      );
      await expectScreenMounted(tester, Screen8TransperantBgScreen);
    });

    testWidgets('CoinStoreScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => CoinStoreScreen.builder(context),
      );
      await expectScreenMounted(tester, CoinStoreScreen);
    });

    testWidgets('WalletTransactionsScreen builds', (tester) async {
      await pumpScreen(
        tester,
        builder: (context) => WalletTransactionsScreen.builder(context),
      );
      await expectScreenMounted(tester, WalletTransactionsScreen);
    });

  });
}
