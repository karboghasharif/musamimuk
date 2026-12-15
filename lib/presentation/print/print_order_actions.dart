import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

import '../../core/app_export.dart';
import '../../core/config/app_payments.dart';
import '../../core/utils/app_toast.dart';
import '../../data/models/print_models.dart';
import '../../data/repositories/print_repository.dart';
import '../../data/services/stripe/print_stripe_service.dart';
import 'print_ui.dart';

/// Shared designer order actions (accept / decline / pay / cancel).
/// Kept out of chat so messaging stays text-only.
class PrintOrderActions {
  PrintOrderActions._();

  static Future<PrintOrder?> acceptQuote({
    required BuildContext context,
    required PrintRepository repo,
    required PrintOrder order,
    required PrintQuote quote,
  }) async {
    final result = await repo.acceptQuote(
      orderId: order.id,
      quoteId: quote.id,
    );
    if (!context.mounted) return null;
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return null;
    }
    return (result as PrintSuccess<PrintOrder>).data;
  }

  static Future<PrintOrder?> declineQuote({
    required BuildContext context,
    required PrintRepository repo,
    required PrintOrder order,
    required PrintQuote quote,
  }) async {
    final result = await repo.declineQuote(
      orderId: order.id,
      quoteId: quote.id,
    );
    if (!context.mounted) return null;
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return null;
    }
    return (result as PrintSuccess<PrintOrder>).data;
  }

  static Future<PrintOrder?> cancelOrder({
    required BuildContext context,
    required PrintRepository repo,
    required PrintOrder order,
  }) async {
    if (!order.canCancel) return null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppDs.surfaceRaised,
        title: Text(
          'lbl_print_cancel_order'.tr,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          'msg_print_cancel_confirm'.tr,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('lbl_cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'lbl_print_cancel_order'.tr,
              style: const TextStyle(color: AppDs.printGold),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return null;
    final result = await repo.cancelOrder(order.id);
    if (!context.mounted) return null;
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return null;
    }
    final cancelled = (result as PrintSuccess<PrintOrder>).data;
    final paymentStatus = cancelled.payment?.status;
    showAppToast(
      paymentStatus == 'refund_pending' || paymentStatus == 'refunded'
          ? 'msg_print_refund_pending'.tr
          : 'msg_print_cancel_ok'.tr,
      type: ToastificationType.success,
    );
    return cancelled;
  }

  static Future<PrintOrder?> pay({
    required BuildContext context,
    required PrintRepository repo,
    required PrintOrder order,
  }) async {
    if (AppPayments.disabled) {
      showAppToast(
        'msg_payments_disabled_ios'.tr,
        type: ToastificationType.warning,
      );
      return null;
    }
    // COD is a local/debug checkout path only — never offer it in release.
    final allowCod = kDebugMode && order.fulfillment == 'delivery';
    final method = await showAppModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return AppDarkSheetTheme(
          child: AppSheetPagePadding(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'lbl_print_protected_pay'.tr,
                  style: AppDs.sheetTitle(theme, color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8.v),
                Text(
                  'msg_print_payment_protected'.tr,
                  style: const TextStyle(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16.v),
                for (final payMethod in ['mada', 'visa', 'applepay'])
                  Padding(
                    padding: EdgeInsets.only(bottom: 8.v),
                    child: PrintGoldButton(
                      label: 'lbl_print_pay_$payMethod'.tr,
                      onPressed: () => Navigator.pop(ctx, payMethod),
                    ),
                  ),
                if (allowCod) ...[
                  SizedBox(height: 4.v),
                  Text(
                    'msg_print_pay_cod_hint'.tr,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8.v),
                  PrintGhostButton(
                    label: 'lbl_print_pay_cod'.tr,
                    icon: Icons.payments_outlined,
                    onPressed: () => Navigator.pop(ctx, 'cod'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (method == null || !context.mounted) return null;

    final paid = await repo.pay(orderId: order.id, method: method);
    if (!context.mounted) return null;
    if (paid is PrintFailure<PrintPaySession>) {
      showAppToast(paid.message, type: ToastificationType.error);
      return null;
    }
    final session = (paid as PrintSuccess<PrintPaySession>).data;
    var orderPaid = session.order;
    final stripe = session.stripe;
    try {
      if (stripe != null && stripe.needsClientPayment) {
        final completed =
            await PrintStripeService.instance.presentPaymentSheet(stripe);
        if (!completed || !context.mounted) return null;
        final intentId = stripe.paymentIntentId;
        if (intentId == null || intentId.isEmpty) {
          showAppToast('msg_print_pay_failed'.tr, type: ToastificationType.error);
          return null;
        }
        final confirmed = await repo.confirmPay(
          orderId: order.id,
          paymentIntentId: intentId,
        );
        if (!context.mounted) return null;
        if (confirmed is PrintFailure<PrintOrder>) {
          showAppToast(confirmed.message, type: ToastificationType.error);
          return null;
        }
        orderPaid = (confirmed as PrintSuccess<PrintOrder>).data;
      }
    } catch (e) {
      if (context.mounted) {
        showAppToast(
          e.toString().replaceFirst('Exception: ', ''),
          type: ToastificationType.error,
        );
      }
      return null;
    }
    return orderPaid;
  }

  static Future<PrintOrder?> payChangeRequest({
    required BuildContext context,
    required PrintRepository repo,
    required PrintOrder order,
    required PrintChangeRequest changeRequest,
  }) async {
    if (AppPayments.disabled) {
      showAppToast(
        'msg_payments_disabled_ios'.tr,
        type: ToastificationType.warning,
      );
      return null;
    }
    final method = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppDs.surfaceRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final allowCod = kDebugMode && order.fulfillment == 'delivery';
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.h, 16.v, 20.h, 20.v),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'lbl_print_pay_change'.tr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                if (changeRequest.deltaAmount != null) ...[
                  SizedBox(height: 6.v),
                  Text(
                    printSar(changeRequest.deltaAmount!),
                    style: const TextStyle(color: AppDs.printGold, fontSize: 14),
                  ),
                ],
                SizedBox(height: 12.v),
                PrintGoldButton(
                  label: 'lbl_print_pay_mada'.tr,
                  onPressed: () => Navigator.pop(ctx, 'mada'),
                ),
                SizedBox(height: 8.v),
                PrintGhostButton(
                  label: 'lbl_print_pay_visa'.tr,
                  onPressed: () => Navigator.pop(ctx, 'visa'),
                ),
                SizedBox(height: 8.v),
                PrintGhostButton(
                  label: 'lbl_print_pay_applepay'.tr,
                  onPressed: () => Navigator.pop(ctx, 'applepay'),
                ),
                if (allowCod) ...[
                  SizedBox(height: 8.v),
                  PrintGhostButton(
                    label: 'lbl_print_pay_cod'.tr,
                    icon: Icons.payments_outlined,
                    onPressed: () => Navigator.pop(ctx, 'cod'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (method == null || !context.mounted) return null;

    final paid = await repo.payChangeRequest(
      orderId: order.id,
      changeRequestId: changeRequest.id,
      method: method,
    );
    if (!context.mounted) return null;
    if (paid is PrintFailure<PrintPaySession>) {
      showAppToast(paid.message, type: ToastificationType.error);
      return null;
    }
    final session = (paid as PrintSuccess<PrintPaySession>).data;
    var orderPaid = session.order;
    final stripe = session.stripe;
    try {
      if (stripe != null && stripe.needsClientPayment) {
        final completed =
            await PrintStripeService.instance.presentPaymentSheet(stripe);
        if (!completed || !context.mounted) return null;
        final intentId = stripe.paymentIntentId;
        if (intentId == null || intentId.isEmpty) {
          showAppToast('msg_print_pay_failed'.tr, type: ToastificationType.error);
          return null;
        }
        final confirmed = await repo.confirmChangePay(
          orderId: order.id,
          changeRequestId: changeRequest.id,
          paymentIntentId: intentId,
        );
        if (!context.mounted) return null;
        if (confirmed is PrintFailure<PrintOrder>) {
          showAppToast(confirmed.message, type: ToastificationType.error);
          return null;
        }
        orderPaid = (confirmed as PrintSuccess<PrintOrder>).data;
      }
    } catch (e) {
      if (context.mounted) {
        showAppToast(
          e.toString().replaceFirst('Exception: ', ''),
          type: ToastificationType.error,
        );
      }
      return null;
    }
    return orderPaid;
  }
}

/// Live competing offers while the order is still open for quotes.
class PrintQuoteOffersBoard extends StatelessWidget {
  const PrintQuoteOffersBoard({
    super.key,
    required this.order,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final PrintOrder order;
  final bool busy;
  final ValueChanged<PrintQuote> onAccept;
  final ValueChanged<PrintQuote> onDecline;

  @override
  Widget build(BuildContext context) {
    if (order.status != 'quote') return const SizedBox.shrink();
    final offers = order.offeredQuotes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'lbl_print_shop_offers'.tr,
          style: const TextStyle(
            color: AppDs.printGold,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (offers.isNotEmpty) ...[
          SizedBox(height: 4.v),
          Text(
            'msg_print_offers_count'.tr.replaceAll(
              '{count}',
              '${offers.length}',
            ),
            style: const TextStyle(color: Colors.white70),
          ),
        ],
        SizedBox(height: 12.v),
        if (offers.isEmpty)
          Container(
            padding: EdgeInsets.all(16.h),
            decoration: BoxDecoration(
              color: AppDs.surfaceRaised,
              borderRadius: BorderRadius.circular(AppDs.radiusMd),
              border: Border.all(color: AppDs.atelierHairline(0.14)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final step in [
                  'msg_print_step_review'.tr,
                  'msg_print_step_compare'.tr,
                  'msg_print_step_accept'.tr,
                ])
                  Padding(
                    padding: EdgeInsets.only(bottom: 8.v),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: AppDs.printGold,
                          size: 18,
                        ),
                        SizedBox(width: 8.h),
                        Expanded(
                          child: Text(
                            step,
                            style: const TextStyle(
                              color: AppDs.textOnDarkSecondary,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          )
        else
          ...offers.map(
            (quote) => Padding(
              padding: EdgeInsets.only(bottom: 8.v),
              child: _OfferCard(
                quote: quote,
                busy: busy,
                onAccept: () => onAccept(quote),
                onDecline: () => onDecline(quote),
              ),
            ),
          ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.quote,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final PrintQuote quote;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final shop = quote.displayShopName;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.h),
      decoration: BoxDecoration(
        color: AppDs.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppDs.printGold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            shop.isEmpty ? 'lbl_print_shop_profile'.tr : shop,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6.v),
          Text(
            '${'lbl_print_shop_price'.tr}: ${printSar(quote.shopTotal ?? quote.total)} · ${quote.etaHours}h',
            style: const TextStyle(
              color: AppDs.printGold,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            '${'lbl_print_system_price'.tr}: ${printSar(quote.total)}',
            style: const TextStyle(color: Colors.white70),
          ),
          if (quote.note != null && quote.note!.trim().isNotEmpty) ...[
            SizedBox(height: 6.v),
            Text(quote.note!, style: const TextStyle(color: Colors.white70)),
          ],
          SizedBox(height: 12.v),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : onDecline,
                  child: Text('lbl_print_decline'.tr),
                ),
              ),
              SizedBox(width: 8.h),
              Expanded(
                child: PrintGoldButton(
                  label: 'lbl_print_accept'.tr,
                  loading: busy,
                  onPressed: onAccept,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Legacy single-offer card (kept for any remaining call sites).
class PrintQuoteDecisionCard extends StatelessWidget {
  const PrintQuoteDecisionCard({
    super.key,
    required this.order,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final PrintOrder order;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return PrintQuoteOffersBoard(
      order: order,
      busy: busy,
      onAccept: (_) => onAccept(),
      onDecline: (_) => onDecline(),
    );
  }
}
