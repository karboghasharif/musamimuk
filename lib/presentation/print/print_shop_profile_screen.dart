import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

import '../../core/app_export.dart';
import '../../core/network/api_utils.dart';
import '../../core/utils/app_toast.dart';
import '../../data/models/print_models.dart';
import '../../data/repositories/print_repository.dart';
import 'print_open_orders_controller.dart';
import 'print_ui.dart';

class PrintShopProfileScreen extends StatefulWidget {
  const PrintShopProfileScreen({
    super.key,
    required this.shopId,
    required this.orderId,
    this.request,
  });

  final int shopId;
  final int orderId;
  final Map<String, dynamic>? request;

  static Widget builder(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final map = args is Map ? args.cast<String, dynamic>() : <String, dynamic>{};
    final request = map['request'];
    return PrintShopProfileScreen(
      shopId: apiParseInt(map['shopId']),
      orderId: apiParseInt(map['orderId']),
      request: request is Map ? request.cast<String, dynamic>() : null,
    );
  }

  @override
  State<PrintShopProfileScreen> createState() => _PrintShopProfileScreenState();
}

class _PrintShopProfileScreenState extends State<PrintShopProfileScreen> {
  final _repo = PrintRepository();
  PrintShopSummary? _shop;
  List<PrintReview> _reviews = const [];
  bool _loading = true;
  bool _chatting = false;
  String? _error;

  bool get _hasPrintRequest {
    final request = widget.request;
    if (request == null) return false;
    return apiParseInt(request['designId']) > 0;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await _repo.shopProfile(widget.shopId);
    if (!mounted) return;
    if (result is PrintFailure<PrintShopSummary>) {
      setState(() {
        _loading = false;
        _error = result.message;
      });
      return;
    }
    setState(() {
      _shop = (result as PrintSuccess<PrintShopSummary>).data;
      _loading = false;
    });
    final reviews = await _repo.shopReviews(widget.shopId);
    if (!mounted) return;
    if (reviews is PrintSuccess<List<PrintReview>>) {
      setState(() => _reviews = reviews.data);
    }
  }

  Future<void> _chat() async {
    if (_chatting) return;
    setState(() => _chatting = true);
    final request = widget.request;
    final PrintResult<PrintOrder> result;
    if (request != null && apiParseInt(request['designId']) > 0) {
      final specMap = request['spec'];
      result = await _repo.createJob(
        designId: apiParseInt(request['designId']),
        spec: specMap is Map
            ? PrintSpec.fromJson(specMap.cast<String, dynamic>())
            : const PrintSpec(
                sizeId: 'a4',
                quantity: 100,
                sides: 1,
                color: 'color',
                paper: '80gsm',
              ),
        shopId: widget.shopId,
        fulfillment: request['fulfillment']?.toString(),
        dropoffAddress: request['dropoffAddress']?.toString(),
        dropoffLat: request['dropoffLat'] is num
            ? (request['dropoffLat'] as num).toDouble()
            : null,
        dropoffLng: request['dropoffLng'] is num
            ? (request['dropoffLng'] as num).toDouble()
            : null,
      );
    } else if (widget.orderId > 0) {
      result = await _repo.startChat(
        shopId: widget.shopId,
        orderId: widget.orderId,
        body: 'lbl_print_hello_shop'.tr,
      );
    } else {
      await _openDirectChat();
      return;
    }
    if (!mounted) return;
    setState(() => _chatting = false);
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    final order = (result as PrintSuccess<PrintOrder>).data;
    // ignore: unawaited_futures
    PrintOpenOrdersController.instance.refresh();
    NavigatorService.pushNamed(
      AppRoutes.printChatScreen,
      arguments: {
        if (order.conversationId != null) 'conversationId': order.conversationId,
        'orderId': order.id,
        'shopId': widget.shopId,
        'viewer': 'customer',
        'thread': 'customer_shop',
      },
    );
  }

  /// Opens the shop thread with no print order.
  Future<void> _openDirectChat() async {
    if (!_chatting) {
      setState(() => _chatting = true);
    }
    final opened = await _repo.openConversation(
      shopId: widget.shopId,
      body: 'lbl_print_hello_shop'.tr,
    );
    if (!mounted) return;
    setState(() => _chatting = false);
    if (opened is PrintFailure<PrintConversation>) {
      showAppToast(opened.message, type: ToastificationType.error);
      return;
    }
    final conversation = (opened as PrintSuccess<PrintConversation>).data;
    NavigatorService.pushNamed(
      AppRoutes.printChatScreen,
      arguments: {
        'conversationId': conversation.id,
        'shopId': widget.shopId,
        'viewer': 'customer',
        'thread': 'customer_shop',
      },
    );
  }

  String _serviceLabel(String raw) {
    final key = 'lbl_print_service_$raw';
    final translated = key.tr;
    if (translated != key) return translated;
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  String _formatHours(Map<String, dynamic> hours) {
    if (hours.isEmpty) return '';
    final open = hours['open']?.toString().trim() ?? '';
    final close = hours['close']?.toString().trim() ?? '';
    if (open.isEmpty && close.isEmpty) return '';
    if (open.isNotEmpty && close.isNotEmpty) {
      return '$open – $close';
    }
    return open.isNotEmpty ? open : close;
  }

  String _ordersLabel(int count) {
    final key = count == 1
        ? 'msg_print_orders_completed_one'
        : 'msg_print_orders_completed';
    final translated = key.tr;
    if (translated.contains('{count}')) {
      return translated.replaceAll('{count}', '$count');
    }
    if (count == 1) return '1 ${'lbl_print_order_singular'.tr}';
    return '$count ${'lbl_print_orders'.tr}';
  }

  List<String> _requestSummaryLines() {
    final request = widget.request;
    if (request == null) return const [];
    final lines = <String>[];
    final specMap = request['spec'];
    if (specMap is Map) {
      final spec = PrintSpec.fromJson(specMap.cast<String, dynamic>());
      final sizeKey = 'lbl_print_size_${spec.sizeId}';
      final sizeLabel = sizeKey.tr == sizeKey ? spec.sizeId : sizeKey.tr;
      final paperKey = 'lbl_print_paper_${spec.paper}';
      final paperLabel = paperKey.tr == paperKey ? spec.paper : paperKey.tr;
      lines.add(sizeLabel);
      lines.add('${spec.quantity} ${'lbl_print_copies'.tr}');
      lines.add(paperLabel);
      lines.add(
        spec.sides == 2
            ? 'lbl_print_sides_double'.tr
            : 'lbl_print_sides_single'.tr,
      );
      lines.add(
        spec.color == 'bw' || spec.color == 'black_white'
            ? 'lbl_print_ink_bw'.tr
            : 'lbl_print_ink_color'.tr,
      );
    }
    final fulfillment = request['fulfillment']?.toString();
    if (fulfillment != null && fulfillment.isNotEmpty) {
      lines.add(
        fulfillment == 'delivery'
            ? 'lbl_print_deliver_to_me'.tr
            : 'lbl_print_pick_up'.tr,
      );
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final shop = _shop;
    final requestLines = _requestSummaryLines();
    final ready = shop != null && _error == null;
    return PrintScaffold(
      title: shop?.name ?? 'lbl_print_shop_profile'.tr,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.white70),
              ),
            )
          : ListView(
              padding: EdgeInsets.all(16.h),
              children: [
                if (requestLines.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.h),
                    decoration: BoxDecoration(
                      color: AppDs.surfaceRaised,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppDs.printGold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'lbl_print_request_summary'.tr,
                          style: TextStyle(
                            color: AppDs.printGold,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.fSize,
                          ),
                        ),
                        SizedBox(height: 10.v),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: requestLines
                              .map(
                                (line) => Chip(
                                  label: Text(line),
                                  backgroundColor: AppDs.atelierInk,
                                  labelStyle: const TextStyle(color: Colors.white),
                                  visualDensity: VisualDensity.compact,
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.v),
                ],
                Row(
                  children: [
                    PrintLevelBadge(
                      label: shop!.levelLabel,
                      labelAr: shop.levelLabelAr,
                    ),
                    if (shop.verified) ...[
                      SizedBox(width: 8.h),
                      Chip(
                        label: Text('lbl_print_verified'.tr),
                        backgroundColor: AppDs.printGold,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ],
                ),
                if (shop.nameAr != null)
                  Text(
                    shop.nameAr!,
                    style: const TextStyle(color: AppDs.textOnDarkSecondary),
                  ),
                SizedBox(height: 8.v),
                Text(
                  '${shop.rating.toStringAsFixed(1)} ★ · ${_ordersLabel(shop.completedOrders)}',
                  style: const TextStyle(color: Colors.white),
                ),
                if (shop.address != null)
                  Text(
                    shop.address!,
                    style: const TextStyle(color: AppDs.textOnDarkSecondary),
                  ),
                SizedBox(height: 16.v),
                Text(
                  shop.about ?? '',
                  style: const TextStyle(color: Colors.white70),
                ),
                if (_formatHours(shop.hours).isNotEmpty) ...[
                  SizedBox(height: 12.v),
                  Text(
                    'lbl_print_hours'.tr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4.v),
                  Text(
                    _formatHours(shop.hours),
                    style: const TextStyle(color: AppDs.textOnDarkSecondary),
                  ),
                ],
                if (shop.services.isNotEmpty) ...[
                  SizedBox(height: 12.v),
                  Text(
                    'lbl_print_services'.tr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 8.v),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: shop.services
                        .map(
                          (s) => Chip(
                            label: Text(_serviceLabel(s)),
                            backgroundColor: AppDs.surfaceRaised,
                            labelStyle: const TextStyle(color: Colors.white),
                          ),
                        )
                        .toList(),
                  ),
                ],
                SizedBox(height: 16.v),
                Text(
                  'lbl_print_verified_reviews'.tr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8.v),
                PrintVerifiedReviewList(reviews: _reviews),
                SizedBox(height: 16.v),
              ],
            ),
      bottom: ready
          ? SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.h, 8.v, 16.h, 12.v),
                child: _hasPrintRequest
                    ? Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _chatting ? null : _openDirectChat,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                side: const BorderSide(color: AppDs.printGold),
                                foregroundColor: AppDs.printGold,
                              ),
                              child: Text('lbl_print_chat'.tr),
                            ),
                          ),
                          SizedBox(width: 10.h),
                          Expanded(
                            child: PrintGoldButton(
                              label: 'lbl_print_request_quote'.tr,
                              loading: _chatting,
                              onPressed: _chat,
                            ),
                          ),
                        ],
                      )
                    : PrintGoldButton(
                        label: 'lbl_print_chat'.tr,
                        loading: _chatting,
                        onPressed: _openDirectChat,
                      ),
              ),
            )
          : null,
    );
  }
}
