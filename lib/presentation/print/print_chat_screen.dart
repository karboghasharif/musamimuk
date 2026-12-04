import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_export.dart';
import '../../core/network/api_utils.dart';
import '../../core/network/authenticated_image.dart';
import '../../core/utils/app_toast.dart';
import '../../data/models/print_models.dart';
import '../../data/repositories/print_repository.dart';
import 'print_live.dart';
import 'print_order_actions.dart';
import 'print_ui.dart';

/// Profile-scoped print chat (designer↔shop or shop↔rider) with optional files.
class PrintChatScreen extends StatefulWidget {
  const PrintChatScreen({
    super.key,
    this.conversationId,
    this.orderId,
    this.shopId,
    this.customerUserId,
    this.riderUserId,
    this.thread = 'customer_shop',
    this.viewer = 'customer',
  });

  final int? conversationId;
  final int? orderId;
  final int? shopId;
  final int? customerUserId;
  final int? riderUserId;
  final String thread;
  final String viewer;

  static Widget builder(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final map = args is Map ? args.cast<String, dynamic>() : <String, dynamic>{};
    return PrintChatScreen(
      conversationId: _optionalInt(map['conversationId']),
      orderId: _optionalInt(map['orderId']),
      shopId: _optionalInt(map['shopId']),
      customerUserId: _optionalInt(map['customerUserId']),
      riderUserId: _optionalInt(map['riderUserId']),
      thread: map['thread']?.toString() ?? 'customer_shop',
      viewer: map['viewer']?.toString() ?? 'customer',
    );
  }

  static int? _optionalInt(dynamic value) {
    final parsed = apiParseInt(value);
    return parsed > 0 ? parsed : null;
  }

  @override
  State<PrintChatScreen> createState() => _PrintChatScreenState();
}

class _PrintChatScreenState extends State<PrintChatScreen> {
  final _repo = PrintRepository();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  PrintConversation? _conversation;
  PrintOrder? _order;
  bool _loading = true;
  bool _busy = false;
  String? _pendingPath;
  String? _pendingName;
  Uint8List? _pendingPreview;
  PrintChatMessage? _replyTo;
  Timer? _poll;
  VoidCallback? _stopLive;

  @override
  void initState() {
    super.initState();
    _bootstrap();
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _reload(scroll: false));
    _stopLive = PrintLive.instance.listen(() => _reload(scroll: false));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _stopLive?.call();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _noShopYet(String message) {
    return message.toLowerCase().contains('no shop');
  }

  bool get _waitingForShop {
    if (_conversation != null) return false;
    final shopId = _order?.shopId ?? widget.shopId;
    return shopId == null || shopId <= 0;
  }

  Future<void> _bootstrap() async {
    if (widget.conversationId != null) {
      await _reload();
      return;
    }
    final opened = await _repo.openConversation(
      shopId: widget.shopId,
      customerUserId: widget.customerUserId,
      riderUserId: widget.riderUserId,
      orderId: widget.orderId,
      thread: widget.thread,
    );
    if (!mounted) return;
    if (opened is PrintFailure<PrintConversation>) {
      // Legacy fallback: open via order messages if conversation API is unavailable.
      if (widget.orderId != null) {
        final order = await _repo.order(widget.orderId!);
        if (!mounted) return;
        if (order is PrintSuccess<PrintOrder>) {
          setState(() {
            _order = order.data;
            _loading = false;
          });
          return;
        }
      }
      setState(() => _loading = false);
      if (!_noShopYet(opened.message)) {
        showAppToast(opened.message, type: ToastificationType.error);
      }
      return;
    }
    setState(() {
      _conversation = (opened as PrintSuccess<PrintConversation>).data;
      _loading = false;
    });
    _scrollToEnd();
    await _loadLinkedOrder();
  }

  Future<void> _loadLinkedOrder() async {
    final orderId = widget.orderId ?? _conversation?.lastOrderId;
    if (orderId == null) return;
    final order = await _repo.order(orderId);
    if (!mounted || order is! PrintSuccess<PrintOrder>) return;
    setState(() => _order = order.data);
  }

  Future<void> _reload({bool scroll = true}) async {
    final id = _conversation?.id ?? widget.conversationId;
    if (id == null) {
      if (widget.orderId != null) {
        final order = await _repo.order(widget.orderId!);
        if (!mounted) return;
        if (order is PrintSuccess<PrintOrder>) {
          setState(() {
            _order = order.data;
            _loading = false;
          });
        }
      }
      return;
    }
    final result = await _repo.conversation(id);
    if (!mounted) return;
    if (result is PrintSuccess<PrintConversation>) {
      final prev = _conversation?.messages.length ?? 0;
      setState(() {
        _conversation = result.data;
        _loading = false;
      });
      if (scroll || result.data.messages.length != prev) {
        _scrollToEnd();
      }
      await _loadLinkedOrder();
    } else {
      setState(() => _loading = false);
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  bool _isMine(PrintChatMessage message) {
    if (widget.viewer == 'shop') return message.from == 'printer';
    if (widget.viewer == 'rider') return message.from == 'rider';
    return message.from == 'customer';
  }

  String _sender(PrintChatMessage message) {
    if (_isMine(message)) return 'lbl_print_you'.tr;
    if (message.from == 'customer') {
      return _conversation?.peerName ??
          _order?.customerName ??
          'lbl_print_designer_chat'.tr;
    }
    if (message.from == 'rider') {
      return _conversation?.peerName ?? 'lbl_print_rider_chat'.tr;
    }
    if (message.from == 'printer') {
      return _conversation?.shopName ??
          _order?.shop?.name ??
          'lbl_print_shop_mode'.tr;
    }
    return 'lbl_print_update'.tr;
  }

  Future<void> _pickFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const [
        'jpg',
        'jpeg',
        'png',
        'pdf',
        'webp',
        'gif',
        'doc',
        'docx',
      ],
    );
    if (file == null || file.path == null) return;
    final fileBytes = file.lengthSync() ?? await file.length() ?? 0;
    if (fileBytes > 5 * 1024 * 1024) {
      showAppToast('msg_print_chat_file_too_large'.tr, type: ToastificationType.error);
      return;
    }
    setState(() {
      _pendingPath = file.path;
      _pendingName = file.name;
      _pendingPreview = null;
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2048,
      );
      if (file == null) return;
      final length = await file.length();
      if (length > 5 * 1024 * 1024) {
        showAppToast(
          'msg_print_chat_file_too_large'.tr,
          type: ToastificationType.error,
        );
        return;
      }
      final preview = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pendingPath = file.path;
        _pendingName = file.name;
        _pendingPreview = preview;
      });
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        'msg_print_chat_photo_failed'.tr,
        type: ToastificationType.error,
      );
    }
  }

  DateTime? _sentAt(PrintChatMessage message) {
    final raw = message.createdAt?.trim() ?? '';
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  bool _startsNewDay(int index) {
    final current = _sentAt(_messages[index]);
    if (current == null) return false;
    if (index == 0) return true;
    final previous = _sentAt(_messages[index - 1]);
    if (previous == null) return true;
    return current.year != previous.year ||
        current.month != previous.month ||
        current.day != previous.day;
  }

  String _dayLabel(DateTime sent) {
    final now = DateTime.now();
    final day = DateTime(sent.year, sent.month, sent.day);
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return 'lbl_print_chat_today'.tr;
    if (day == today.subtract(const Duration(days: 1))) {
      return 'lbl_print_chat_yesterday'.tr;
    }
    return DateFormat('d MMM yyyy').format(sent);
  }

  String _timeLabel(PrintChatMessage message) {
    final sent = _sentAt(message);
    if (sent == null) return '';
    return DateFormat('h:mm a').format(sent);
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if ((body.isEmpty && _pendingPath == null) || _busy) return;
    setState(() => _busy = true);

    final conversationId = _conversation?.id ?? widget.conversationId;
    if (conversationId != null) {
      final result = await _repo.sendConversationMessage(
        conversationId: conversationId,
        body: body.isEmpty ? null : body,
        orderId: widget.orderId ?? _conversation?.lastOrderId,
        replyToId: _replyTo?.id,
        attachmentPath: _pendingPath,
        attachmentName: _pendingName,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (result is PrintFailure<PrintConversation>) {
        showAppToast(result.message, type: ToastificationType.error);
        return;
      }
      _input.clear();
      setState(() {
        _conversation = (result as PrintSuccess<PrintConversation>).data;
        _pendingPath = null;
        _pendingName = null;
        _pendingPreview = null;
        _replyTo = null;
      });
      _scrollToEnd();
      return;
    }

    if (widget.orderId == null) {
      setState(() => _busy = false);
      showAppToast('msg_print_chat_unavailable'.tr, type: ToastificationType.error);
      return;
    }
    final legacy = await _repo.sendMessage(
      orderId: widget.orderId!,
      body: body.isEmpty ? null : body,
      thread: widget.thread,
      attachmentPath: _pendingPath,
      attachmentName: _pendingName,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (legacy is PrintFailure<PrintOrder>) {
      showAppToast(legacy.message, type: ToastificationType.error);
      return;
    }
    _input.clear();
    setState(() {
      _order = (legacy as PrintSuccess<PrintOrder>).data;
      _pendingPath = null;
      _pendingName = null;
      _pendingPreview = null;
    });
    _scrollToEnd();
  }

  Future<void> _editCustomOffer() async {
    final orderId = widget.orderId ?? _conversation?.lastOrderId ?? _order?.id;
    final current = _order?.activeCustomOffer;
    if (orderId == null || _busy) return;
    final amountCtrl = TextEditingController(
      text: current == null ? '' : current.amount.toString(),
    );
    final etaCtrl = TextEditingController(
      text: current == null ? '24' : '${current.etaHours}',
    );
    final noteCtrl = TextEditingController(text: current?.note ?? '');
    final expiryCtrl = TextEditingController();
    final revisionsCtrl = TextEditingController(
      text: current?.revisionsCount?.toString() ?? '',
    );
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppDs.surfaceRaised,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16.h,
            16.v,
            16.h,
            16.v + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                (current?.isOpen == true
                        ? 'lbl_print_modify_offer'
                        : 'lbl_print_create_offer')
                    .tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              SizedBox(height: 12.v),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'lbl_print_offer_amount'.tr,
                  labelStyle: const TextStyle(color: Colors.white70),
                ),
              ),
              SizedBox(height: 8.v),
              TextField(
                controller: etaCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'lbl_print_offer_eta'.tr,
                  labelStyle: const TextStyle(color: Colors.white70),
                ),
              ),
              SizedBox(height: 8.v),
              TextField(
                controller: noteCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'lbl_print_offer_note'.tr,
                  labelStyle: const TextStyle(color: Colors.white70),
                ),
              ),
              SizedBox(height: 8.v),
              TextField(
                controller: expiryCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'lbl_print_offer_expiry_hours'.tr,
                  labelStyle: const TextStyle(color: Colors.white70),
                ),
              ),
              SizedBox(height: 8.v),
              TextField(
                controller: revisionsCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'lbl_print_offer_revisions'.tr,
                  labelStyle: const TextStyle(color: Colors.white70),
                ),
              ),
              SizedBox(height: 12.v),
              PrintGoldButton(
                label: (current?.isOpen == true
                        ? 'lbl_print_modify_offer'
                        : 'lbl_print_create_offer')
                    .tr,
                onPressed: () {
                  final amount = double.tryParse(amountCtrl.text.trim());
                  final eta = int.tryParse(etaCtrl.text.trim());
                  if (amount == null || amount <= 0 || eta == null || eta < 1) {
                    return;
                  }
                  if (noteCtrl.text.trim().length < 3) return;
                  Navigator.of(sheetContext).pop(true);
                },
              ),
            ],
          ),
        );
      },
    );
    final amount = double.tryParse(amountCtrl.text.trim());
    final eta = int.tryParse(etaCtrl.text.trim());
    final note = noteCtrl.text.trim();
    final expiry = int.tryParse(expiryCtrl.text.trim());
    final revisions = int.tryParse(revisionsCtrl.text.trim());
    amountCtrl.dispose();
    etaCtrl.dispose();
    noteCtrl.dispose();
    expiryCtrl.dispose();
    revisionsCtrl.dispose();
    if (submitted != true || amount == null || eta == null || !mounted) return;
    setState(() => _busy = true);
    final open = current?.isOpen == true ? current : null;
    final result = open == null
        ? await _repo.createCustomOffer(
            orderId: orderId,
            amount: amount,
            etaHours: eta,
            note: note,
            expiresInHours: expiry,
            revisionsCount: revisions,
          )
        : await _repo.updateCustomOffer(
            orderId: orderId,
            offerId: open.id,
            amount: amount,
            etaHours: eta,
            note: note,
            expiresInHours: expiry,
            revisionsCount: revisions,
          );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    setState(() => _order = (result as PrintSuccess<PrintOrder>).data);
    await _reload();
  }

  Future<void> _askOfferChanges(int orderId, int offerId) async {
    if (orderId <= 0 || offerId <= 0 || _busy) return;
    final noteCtrl = TextEditingController();
    final note = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppDs.surfaceRaised,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16.h,
            16.v,
            16.h,
            16.v + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'lbl_print_ask_changes'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              SizedBox(height: 12.v),
              TextField(
                controller: noteCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'lbl_print_offer_note'.tr,
                  labelStyle: const TextStyle(color: Colors.white70),
                ),
              ),
              SizedBox(height: 12.v),
              PrintGoldButton(
                label: 'lbl_print_ask_changes'.tr,
                onPressed: () {
                  final text = noteCtrl.text.trim();
                  if (text.length < 3) return;
                  Navigator.of(sheetContext).pop(text);
                },
              ),
            ],
          ),
        );
      },
    );
    final saved = note ?? noteCtrl.text.trim();
    noteCtrl.dispose();
    if (note == null || !mounted) return;
    await _actOnCustomOffer(
      () => _repo.askCustomOfferChanges(
        orderId: orderId,
        offerId: offerId,
        note: saved,
      ),
    );
  }

  Future<void> _actOnCustomOffer(
    Future<PrintResult<PrintOrder>> Function() action,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    setState(() => _order = (result as PrintSuccess<PrintOrder>).data);
    await _reload();
  }

  Future<void> _quoteDesignerOffer(PrintChatMessage message) async {
    final orderId = message.orderId ?? widget.orderId ?? _order?.id;
    final amount = message.offerAmount;
    if (orderId == null || amount == null || _busy) return;
    setState(() => _busy = true);
    final result = await _repo.createQuote(orderId: orderId, shopTotal: amount);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    showAppToast('Quote offered', type: ToastificationType.success);
    await _reload();
  }

  Future<void> _openAttachment(PrintChatAttachment attachment) async {
    final url = attachment.url;
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  List<PrintChatMessage> get _messages {
    if (_conversation != null) return _conversation!.messages;
    if (_order != null) {
      return _order!.messages
          .where(
            (m) =>
                m.thread == widget.thread &&
                (m.from != 'system' || m.isChangeRequestCard),
          )
          .toList();
    }
    return const [];
  }

  Widget _chatWaiting(int? orderId) {
    return Padding(
      padding: EdgeInsets.all(AppDs.space4.h),
      child: Column(
        children: [
          const Spacer(),
          PrintEmptyWork(
            icon: Icons.storefront_outlined,
            title: 'msg_print_chat_waiting_title'.tr,
            body: 'msg_print_chat_waiting_body'.tr,
          ),
          SizedBox(height: AppDs.space4.v),
          if (orderId != null)
            PrintGoldButton(
              label: 'lbl_print_view_order'.tr,
              onPressed: () => NavigatorService.pushNamed(
                AppRoutes.printTrackingScreen,
                arguments: {'orderId': orderId},
              ),
            ),
          const Spacer(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _conversation?.peerName ??
        (_conversation?.shopName) ??
        (_order == null
            ? 'lbl_print_chat'.tr
            : (_conversation?.peerName ??
                (widget.viewer == 'shop'
                    ? (_order?.customerName ?? 'lbl_print_designer_chat'.tr)
                    : (_order?.shop?.name ?? 'lbl_print_chat'.tr))));
    final openOffer = _order?.activeCustomOffer;
    final shopCanOffer = widget.viewer == 'shop' &&
        widget.thread == 'customer_shop' &&
        _order?.status == 'quote';
    final quoteReady = widget.viewer == 'customer' &&
        widget.thread == 'customer_shop' &&
        _order?.offeredQuote != null;
    final orderId = widget.orderId ?? _conversation?.lastOrderId ?? _order?.id;

    return PrintScaffold(
      title: title,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _waitingForShop
          ? _chatWaiting(orderId)
          : Column(
              children: [
                if (quoteReady && orderId != null)
                  Material(
                    color: AppDs.surfaceRaised,
                    child: InkWell(
                      onTap: () {
                        NavigatorService.pushNamed(
                          AppRoutes.printTrackingScreen,
                          arguments: {'orderId': orderId},
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.h,
                          vertical: 12.v,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.request_quote_outlined,
                              color: AppDs.printGold,
                            ),
                            SizedBox(width: 10.h),
                            Expanded(
                              child: Text(
                                'msg_print_quote_on_order'.tr,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                            Text(
                              'lbl_print_view_order'.tr,
                              style: const TextStyle(
                                color: AppDs.printGold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (_conversation?.lastOrderNumber != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.h, 8.v, 16.h, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${'lbl_print_latest_order'.tr} #${_conversation!.lastOrderNumber}',
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    controller: _scroll,
                    padding: EdgeInsets.all(16.h),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      if (msg.isCustomOffer) {
                        final sent = _sentAt(msg);
                        final offer = PrintCustomOffer.fromJson(msg.meta ?? const {});
                        return Column(
                          children: [
                            if (sent != null && _startsNewDay(index))
                              Padding(
                                padding: EdgeInsets.only(bottom: 8.v),
                                child: Text(
                                  _dayLabel(sent),
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            _CustomOfferCard(
                              offer: offer,
                              mine: _isMine(msg),
                              viewer: widget.viewer,
                              busy: _busy,
                              canPay: widget.viewer == 'customer' &&
                                  _order?.status == 'awaiting_payment' &&
                                  offer.status == 'accepted',
                              onAccept: () => _actOnCustomOffer(
                                () => _repo.acceptCustomOffer(
                                  orderId: orderId ?? msg.orderId ?? 0,
                                  offerId: offer.id,
                                ),
                              ),
                              onDecline: () => _actOnCustomOffer(
                                () => _repo.declineCustomOffer(
                                  orderId: orderId ?? msg.orderId ?? 0,
                                  offerId: offer.id,
                                ),
                              ),
                              onAskChanges: () => _askOfferChanges(
                                orderId ?? msg.orderId ?? 0,
                                offer.id,
                              ),
                              onWithdraw: () => _actOnCustomOffer(
                                () => _repo.withdrawCustomOffer(
                                  orderId: orderId ?? msg.orderId ?? 0,
                                  offerId: offer.id,
                                ),
                              ),
                              onPay: _order == null
                                  ? null
                                  : () async {
                                      final paid = await PrintOrderActions.pay(
                                        context: context,
                                        repo: _repo,
                                        order: _order!,
                                      );
                                      if (!mounted || paid == null) return;
                                      setState(() => _order = paid);
                                      await _reload();
                                    },
                            ),
                          ],
                        );
                      }
                      if (msg.isChangeRequestCard) {
                        final sent = _sentAt(msg);
                        return Column(
                          children: [
                            if (sent != null && _startsNewDay(index))
                              Padding(
                                padding: EdgeInsets.only(bottom: 8.v),
                                child: Text(
                                  _dayLabel(sent),
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            _ChangeRequestChatCard(
                              message: msg,
                              viewer: widget.viewer,
                              busy: _busy,
                              orderId: orderId ??
                                  msg.orderId ??
                                  _order?.id ??
                                  _conversation?.lastOrderId,
                              onDecided: () => _reload(scroll: false),
                            ),
                            if (_timeLabel(msg).isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(bottom: 8.v),
                                child: Text(
                                  _timeLabel(msg),
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                          ],
                        );
                      }
                      final mine = _isMine(msg);
                      final reply = msg.replyTo;
                      final sent = _sentAt(msg);
                      return Column(
                        children: [
                          if (sent != null && _startsNewDay(index))
                            Padding(
                              padding: EdgeInsets.only(bottom: 8.v),
                              child: Text(
                                _dayLabel(sent),
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          Align(
                        alignment:
                            mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () => setState(() => _replyTo = msg),
                          child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                          ),
                          child: Container(
                            margin: EdgeInsets.only(bottom: 8.v),
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.h,
                              vertical: 10.v,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  mine ? AppDs.printGold : AppDs.surfaceRaised,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: Radius.circular(mine ? 16 : 4),
                                bottomRight: Radius.circular(mine ? 4 : 16),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (reply != null)
                                  Padding(
                                    padding: EdgeInsets.only(bottom: 6.v),
                                    child: Text(
                                      reply['body']?.toString() ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: mine ? Colors.black54 : Colors.white54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                Text(
                                  _sender(msg),
                                  style: TextStyle(
                                    color: mine
                                        ? Colors.black54
                                        : AppDs.printGold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (msg.body.trim().isNotEmpty &&
                                    !(msg.attachment?.isImage == true &&
                                        msg.body.trim() ==
                                            (msg.attachment?.name ?? '').trim())) ...[
                                  SizedBox(height: 2.v),
                                  Text(
                                    msg.body,
                                    style: TextStyle(
                                      color: mine ? Colors.black : Colors.white,
                                    ),
                                  ),
                                ],
                                if (msg.isDesignerOffer &&
                                    widget.viewer == 'shop' &&
                                    msg.offerAmount != null) ...[
                                  SizedBox(height: 8.v),
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _quoteDesignerOffer(msg),
                                    child: Text('lbl_print_use_offer'.tr),
                                  ),
                                ],
                                if (msg.attachment != null)
                                  _ChatAttachment(
                                    attachment: msg.attachment!,
                                    mine: mine,
                                    onOpen: () => _openAttachment(msg.attachment!),
                                  ),
                                if (_timeLabel(msg).isNotEmpty) ...[
                                  SizedBox(height: 4.v),
                                  Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Text(
                                      _timeLabel(msg),
                                      style: TextStyle(
                                        color: mine
                                            ? Colors.black54
                                            : Colors.white54,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                if (shopCanOffer && orderId != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.h, 0, 16.h, 8.v),
                    child: Row(
                      children: [
                        TextButton.icon(
                          onPressed: _busy ? null : _editCustomOffer,
                          icon: const Icon(Icons.sell_outlined, color: AppDs.printGold),
                          label: Text(
                            (openOffer?.isOpen == true
                                    ? 'lbl_print_modify_offer'
                                    : 'lbl_print_create_offer')
                                .tr,
                            style: const TextStyle(color: AppDs.printGold),
                          ),
                        ),
                        if (openOffer?.isOpen == true)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _actOnCustomOffer(
                                      () => _repo.withdrawCustomOffer(
                                        orderId: orderId,
                                        offerId: openOffer!.id,
                                      ),
                                    ),
                            child: Text(
                              'lbl_print_withdraw_offer'.tr,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (_replyTo != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.h, 0, 8.h, 4.v),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${'msg_print_replying_to'.tr}: ${_replyTo!.body}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _replyTo = null),
                          icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                        ),
                      ],
                    ),
                  ),
                if (_pendingPreview != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.h, 0, 16.h, 8.v),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _pendingPreview!,
                          height: 96.v,
                          width: 96.v,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                if (_pendingName != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.h, 0, 16.h, 8.v),
                    child: Row(
                      children: [
                        const Icon(Icons.attach_file, color: AppDs.printGold, size: 18),
                        SizedBox(width: 6.h),
                        Expanded(
                          child: Text(
                            _pendingName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() {
                            _pendingPath = null;
                            _pendingName = null;
                            _pendingPreview = null;
                          }),
                          icon: const Icon(Icons.close, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(8.h, 0, 8.h, 16.v),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _busy
                            ? null
                            : () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, color: AppDs.printGold),
                        tooltip: 'lbl_print_chat_gallery'.tr,
                      ),
                      IconButton(
                        onPressed: _busy
                            ? null
                            : () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined, color: AppDs.printGold),
                        tooltip: 'lbl_print_chat_camera'.tr,
                      ),
                      IconButton(
                        onPressed: _busy ? null : _pickFile,
                        icon: const Icon(Icons.attach_file, color: AppDs.printGold),
                        tooltip: 'lbl_print_attach_file'.tr,
                      ),
                      Expanded(
                        child: TextField(
                          controller: _input,
                          onSubmitted: (_) => _send(),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'lbl_print_message_hint'.tr,
                            hintStyle: const TextStyle(
                              color: AppDs.textOnDarkSecondary,
                            ),
                            filled: true,
                            fillColor: AppDs.surfaceRaised,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _busy ? null : _send,
                        icon: const Icon(Icons.send, color: AppDs.printGold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _CustomOfferCard extends StatelessWidget {
  const _CustomOfferCard({
    required this.offer,
    required this.mine,
    required this.viewer,
    required this.busy,
    required this.canPay,
    required this.onAccept,
    required this.onDecline,
    required this.onAskChanges,
    required this.onWithdraw,
    required this.onPay,
  });

  final PrintCustomOffer offer;
  final bool mine;
  final String viewer;
  final bool busy;
  final bool canPay;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onAskChanges;
  final VoidCallback onWithdraw;
  final VoidCallback? onPay;

  String get _statusLabel {
    switch (offer.status) {
      case 'accepted':
        return 'lbl_print_offer_accepted'.tr;
      case 'declined':
        return 'lbl_print_offer_declined'.tr;
      case 'withdrawn':
        return 'lbl_print_offer_withdrawn'.tr;
      case 'expired':
        return 'lbl_print_offer_expired'.tr;
      case 'needs_changes':
        return 'lbl_print_offer_needs_changes'.tr;
      default:
        return 'lbl_print_offer_pending'.tr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final revisions = offer.revisionsCount == null
        ? 'lbl_print_unlimited'.tr
        : '${offer.revisionsCount}';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: MediaQuery.sizeOf(context).width * 0.84,
        margin: EdgeInsets.only(bottom: 8.v),
        padding: EdgeInsets.symmetric(horizontal: 14.h, vertical: 12.v),
        decoration: BoxDecoration(
          color: AppDs.surfaceRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppDs.printGold.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'lbl_print_custom_offer'.tr,
              style: const TextStyle(
                color: AppDs.printGold,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 4.v),
            Text(
              _statusLabel,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            SizedBox(height: 8.v),
            Text(
              '${offer.currency} ${offer.amount.toStringAsFixed(2)} · ${offer.etaHours}h',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            if ((offer.note ?? '').isNotEmpty) ...[
              SizedBox(height: 6.v),
              Text(offer.note!, style: const TextStyle(color: Colors.white)),
            ],
            SizedBox(height: 4.v),
            Text(
              '${'lbl_print_revisions'.tr}: $revisions',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            if ((offer.changeNote ?? '').isNotEmpty) ...[
              SizedBox(height: 6.v),
              Text(
                offer.changeNote!,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
            if (viewer == 'customer' && offer.status == 'pending') ...[
              SizedBox(height: 8.v),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: busy ? null : onAccept,
                    child: Text('lbl_print_accept'.tr),
                  ),
                  TextButton(
                    onPressed: busy ? null : onDecline,
                    child: Text('lbl_print_decline'.tr),
                  ),
                  TextButton(
                    onPressed: busy ? null : onAskChanges,
                    child: Text('lbl_print_ask_changes'.tr),
                  ),
                ],
              ),
            ],
            if (viewer == 'shop' && offer.isOpen)
              TextButton(
                onPressed: busy ? null : onWithdraw,
                child: Text('lbl_print_withdraw_offer'.tr),
              ),
            if (canPay && onPay != null)
              PrintGoldButton(
                label: 'lbl_print_pay_now'.tr,
                onPressed: busy ? null : onPay,
              ),
          ],
        ),
      ),
    );
  }
}

class _ChatAttachment extends StatelessWidget {
  const _ChatAttachment({
    required this.attachment,
    required this.mine,
    required this.onOpen,
  });

  final PrintChatAttachment attachment;
  final bool mine;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final url = attachment.url?.trim() ?? '';
    if (attachment.isImage && url.isNotEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: 8.v),
        child: GestureDetector(
          onTap: onOpen,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image(
              image: musamiAuthenticatedNetworkImage(url),
              width: 220,
              height: 160,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fileRow(),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: 8.v),
      child: _fileRow(),
    );
  }

  Widget _fileRow() {
    return InkWell(
      onTap: onOpen,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.h, vertical: 8.v),
        decoration: BoxDecoration(
          color: mine
              ? Colors.black.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              attachment.isImage ? Icons.image_outlined : Icons.attach_file,
              size: 18,
              color: mine ? Colors.black87 : AppDs.printGold,
            ),
            SizedBox(width: 6.h),
            Flexible(
              child: Text(
                attachment.name ?? 'lbl_print_attachment'.tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: mine ? Colors.black87 : Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangeRequestChatCard extends StatefulWidget {
  const _ChangeRequestChatCard({
    required this.message,
    required this.viewer,
    required this.busy,
    required this.orderId,
    required this.onDecided,
  });

  final PrintChatMessage message;
  final String viewer;
  final bool busy;
  final int? orderId;
  final VoidCallback onDecided;

  @override
  State<_ChangeRequestChatCard> createState() => _ChangeRequestChatCardState();
}

class _ChangeRequestChatCardState extends State<_ChangeRequestChatCard> {
  bool _acting = false;

  int? get _crId =>
      widget.message.changeRequestId ??
      PrintChatScreen._optionalInt(widget.message.meta?['change_request_id']);

  String get _status =>
      widget.message.meta?['status']?.toString() ??
      widget.message.changeRequestStatus ??
      'pending';

  Future<void> _accept() async {
    final orderId = widget.orderId;
    final crId = _crId;
    if (orderId == null || crId == null || _acting || widget.busy) return;
    setState(() => _acting = true);
    final result = await PrintRepository().acceptChangeRequest(
      orderId: orderId,
      changeRequestId: crId,
    );
    if (!mounted) return;
    setState(() => _acting = false);
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    showAppToast('msg_print_change_accepted'.tr);
    widget.onDecided();
  }

  Future<void> _reject() async {
    final orderId = widget.orderId;
    final crId = _crId;
    if (orderId == null || crId == null || _acting || widget.busy) return;
    final noteCtrl = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppDs.surfaceRaised,
        title: Text(
          'lbl_print_reject'.tr,
          style: const TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'msg_print_change_reject_hint'.tr,
            hintStyle: const TextStyle(color: Colors.white54),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('lbl_print_decline'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, noteCtrl.text.trim()),
            child: Text('lbl_print_reject'.tr),
          ),
        ],
      ),
    );
    noteCtrl.dispose();
    if (note == null || note.length < 3 || !mounted) return;

    setState(() => _acting = true);
    final result = await PrintRepository().rejectChangeRequest(
      orderId: orderId,
      changeRequestId: crId,
      shopNote: note,
    );
    if (!mounted) return;
    setState(() => _acting = false);
    if (result is PrintFailure<PrintOrder>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    showAppToast('msg_print_change_rejected'.tr);
    widget.onDecided();
  }

  @override
  Widget build(BuildContext context) {
    final canDecide = widget.viewer == 'shop' && _status == 'pending';
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.9,
        ),
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.only(bottom: 10.v),
          padding: EdgeInsets.all(14.h),
          decoration: BoxDecoration(
            color: AppDs.surfaceRaised,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppDs.printGold.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'lbl_print_change_request'.tr,
                style: const TextStyle(
                  color: AppDs.printGold,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              SizedBox(height: 4.v),
              Text(
                widget.message.body,
                style: const TextStyle(color: Colors.white, height: 1.35),
              ),
              if (canDecide) ...[
                SizedBox(height: 12.v),
                Row(
                  children: [
                    Expanded(
                      child: PrintGoldButton(
                        label: 'lbl_print_accept'.tr,
                        loading: _acting,
                        onPressed: _acting ? null : _accept,
                      ),
                    ),
                    SizedBox(width: 8.h),
                    Expanded(
                      child: PrintGhostButton(
                        label: 'lbl_print_reject'.tr,
                        onPressed: _acting ? null : _reject,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
