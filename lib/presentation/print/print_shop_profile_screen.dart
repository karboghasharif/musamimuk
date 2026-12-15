import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

import '../../core/app_export.dart';
import '../../core/network/api_utils.dart';
import '../../core/network/authenticated_image.dart';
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

  void _openPortfolio(PrintPortfolioItem item, List<PrintPortfolioItem> all) {
    final urls = all
        .map((e) => e.imageUrl?.trim() ?? '')
        .where((u) => u.isNotEmpty)
        .toList();
    final start = urls.indexOf(item.imageUrl?.trim() ?? '');
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.black,
          insetPadding: EdgeInsets.symmetric(horizontal: 12.h, vertical: 24.v),
          child: Stack(
            children: [
              PageView.builder(
                controller: PageController(initialPage: start < 0 ? 0 : start),
                itemCount: urls.length,
                itemBuilder: (_, index) {
                  return InteractiveViewer(
                    child: Center(
                      child: Image(
                        image: musamiAuthenticatedNetworkImage(urls[index]),
                        fit: BoxFit.contain,
                      ),
                    ),
                  );
                },
              ),
              Positioned(
                top: 8.v,
                right: 8.h,
                child: IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String label) {
    return Text(
      label,
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w800,
        fontSize: 15.fSize,
      ),
    );
  }

  Widget _statChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.h, vertical: 8.v),
      decoration: BoxDecoration(
        color: AppDs.surfaceRaised,
        borderRadius: BorderRadius.circular(AppDs.radiusMd),
        border: Border.all(color: AppDs.atelierHairline(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.adaptSize, color: AppDs.printGold),
          SizedBox(width: 6.h),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 12.fSize,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = _shop;
    final requestLines = _requestSummaryLines();
    final ready = shop != null && _error == null;
    final showQuoteAction = _hasPrintRequest || widget.orderId > 0;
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
              padding: EdgeInsets.fromLTRB(16.h, 16.v, 16.h, 24.v),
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
                                  labelStyle:
                                      const TextStyle(color: Colors.white),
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
                // Identity
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: (shop!.logoUrl ?? '').trim().isNotEmpty
                          ? Image(
                              image: musamiAuthenticatedNetworkImage(
                                shop.logoUrl!.trim(),
                              ),
                              width: 72.adaptSize,
                              height: 72.adaptSize,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _ProfileAvatarFallback(
                                name: shop.name,
                              ),
                            )
                          : _ProfileAvatarFallback(name: shop.name),
                    ),
                    SizedBox(width: 12.h),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8.h,
                            runSpacing: 6.v,
                            children: [
                              PrintLevelBadge(
                                label: shop.levelLabel,
                                labelAr: shop.levelLabelAr,
                              ),
                              if (shop.verified)
                                Chip(
                                  label: Text('lbl_print_verified'.tr),
                                  backgroundColor: AppDs.printGold,
                                  visualDensity: VisualDensity.compact,
                                ),
                              if (shop.openNow)
                                Chip(
                                  label: Text('lbl_print_open_now'.tr),
                                  backgroundColor: const Color(0xFF1B5E20),
                                  labelStyle:
                                      const TextStyle(color: Colors.white),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          SizedBox(height: 8.v),
                          Text(
                            shop.name,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 18.fSize,
                            ),
                          ),
                          if ((shop.nameAr ?? '').trim().isNotEmpty)
                            Text(
                              shop.nameAr!,
                              style: const TextStyle(
                                color: AppDs.textOnDarkSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.v),
                Text(
                  '${shop.rating.toStringAsFixed(1)} ★'
                  '${shop.reviewCount > 0 ? ' · ${shop.reviewCount}' : ''}'
                  ' · ${_ordersLabel(shop.completedOrders)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if ((shop.address ?? '').trim().isNotEmpty ||
                    (shop.district ?? '').trim().isNotEmpty) ...[
                  SizedBox(height: 6.v),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.place_outlined,
                        size: 16.adaptSize,
                        color: AppDs.textOnDarkSecondary,
                      ),
                      SizedBox(width: 4.h),
                      Expanded(
                        child: Text(
                          [
                            if ((shop.district ?? '').trim().isNotEmpty)
                              shop.district!.trim(),
                            if ((shop.address ?? '').trim().isNotEmpty)
                              shop.address!.trim(),
                            if (shop.distanceKm != null)
                              '${shop.distanceKm!.toStringAsFixed(1)} km',
                          ].join(' · '),
                          style: const TextStyle(
                            color: AppDs.textOnDarkSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                SizedBox(height: 12.v),
                Wrap(
                  spacing: 8.h,
                  runSpacing: 8.v,
                  children: [
                    if (shop.responseMins > 0)
                      _statChip(
                        icon: Icons.timer_outlined,
                        label:
                            '${'lbl_print_response_time'.tr} · ${shop.responseMins} ${'lbl_print_mins'.tr}',
                      ),
                    if (shop.startingPrice > 0)
                      _statChip(
                        icon: Icons.payments_outlined,
                        label: printSar(shop.startingPrice),
                      ),
                    if (shop.levelProgress != null)
                      _statChip(
                        icon: Icons.emoji_events_outlined,
                        label: printLocalizedLabel(
                              shop.levelProgress!.label,
                              shop.levelProgress!.labelAr,
                            ).isNotEmpty
                            ? printLocalizedLabel(
                                shop.levelProgress!.label,
                                shop.levelProgress!.labelAr,
                              )
                            : 'L${shop.level}',
                      ),
                  ],
                ),
                if ((shop.about ?? '').trim().isNotEmpty) ...[
                  SizedBox(height: 18.v),
                  _sectionTitle('lbl_print_about'.tr),
                  SizedBox(height: 6.v),
                  Text(
                    shop.about!.trim(),
                    style: const TextStyle(
                      color: Colors.white70,
                      height: 1.4,
                    ),
                  ),
                ],
                if (_formatHours(shop.hours).isNotEmpty) ...[
                  SizedBox(height: 18.v),
                  _sectionTitle('lbl_print_hours'.tr),
                  SizedBox(height: 6.v),
                  Text(
                    _formatHours(shop.hours),
                    style: const TextStyle(color: AppDs.textOnDarkSecondary),
                  ),
                ],
                if (shop.services.isNotEmpty) ...[
                  SizedBox(height: 18.v),
                  _sectionTitle('lbl_print_services'.tr),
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
                SizedBox(height: 18.v),
                _sectionTitle('lbl_print_portfolio'.tr),
                SizedBox(height: 8.v),
                if (shop.portfolio.isEmpty)
                  PrintEmptyWork(
                    icon: Icons.photo_library_outlined,
                    title: 'msg_print_portfolio_empty'.tr,
                    body: 'msg_print_portfolio_empty_hint'.tr,
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: shop.portfolio.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8.v,
                      crossAxisSpacing: 8.h,
                    ),
                    itemBuilder: (context, index) {
                      final item = shop.portfolio[index];
                      final url = item.imageUrl?.trim() ?? '';
                      return Material(
                        color: AppDs.surfaceRaised,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: url.isEmpty
                              ? null
                              : () => _openPortfolio(item, shop.portfolio),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: url.isEmpty
                                ? const ColoredBox(
                                    color: Colors.white12,
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: Colors.white54,
                                    ),
                                  )
                                : Image(
                                    image:
                                        musamiAuthenticatedNetworkImage(url),
                                    fit: BoxFit.cover,
                                  ),
                          ),
                        ),
                      );
                    },
                  ),
                SizedBox(height: 18.v),
                Row(
                  children: [
                    Expanded(
                      child: _sectionTitle('lbl_print_verified_reviews'.tr),
                    ),
                    if (_reviews.isNotEmpty)
                      Text(
                        '${_reviews.length}',
                        style: const TextStyle(
                          color: AppDs.printGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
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
                child: showQuoteAction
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
                              label: _hasPrintRequest
                                  ? 'lbl_print_request_quote'.tr
                                  : 'lbl_print_message_shop'.tr,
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

class _ProfileAvatarFallback extends StatelessWidget {
  const _ProfileAvatarFallback({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    return Container(
      width: 72.adaptSize,
      height: 72.adaptSize,
      color: const Color(0xFF2A2A2A),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: AppDs.printGold,
          fontWeight: FontWeight.w800,
          fontSize: 28.fSize,
        ),
      ),
    );
  }
}
