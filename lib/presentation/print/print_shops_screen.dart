import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';

import '../../core/app_export.dart';
import '../../core/utils/app_toast.dart';
import '../../core/network/api_utils.dart';
import '../../core/network/authenticated_image.dart';
import '../../data/models/print_models.dart';
import '../../data/repositories/print_repository.dart';
import 'print_location_picker.dart';
import 'print_ui.dart';

/// Designer verified-shops browser with distance filter. Opened from Find shops.
class PrintShopsScreen extends StatefulWidget {
  const PrintShopsScreen({super.key, this.orderId = 0, this.request});

  final int orderId;
  final Map<String, dynamic>? request;

  static const defaultRadiusKm = 50.0;
  static const presetRadiiKm = <double>[25, 50, 100];
  static const maxCustomRadiusKm = 500.0;

  static Widget builder(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final map = args is Map ? args.cast<String, dynamic>() : <String, dynamic>{};
    // Carry print specs / design when opened from Print settings (S16-11).
    final hasRequest = map['designId'] != null || map['spec'] != null;
    final request = hasRequest ? map : null;
    return PrintShopsScreen(
      orderId: apiParseInt(map['orderId']),
      request: request,
    );
  }

  @override
  State<PrintShopsScreen> createState() => _PrintShopsScreenState();
}

class _PrintShopsScreenState extends State<PrintShopsScreen> {
  final _repo = PrintRepository();
  final _search = TextEditingController();
  List<PrintShopSummary> _shops = const [];
  bool _loading = true;
  bool _locating = true;
  bool _openNow = true;
  String _sort = 'trusted';
  String? _error;
  double _lat = kPrintMapFallback.latitude;
  double _lng = kPrintMapFallback.longitude;
  double _radiusKm = PrintShopsScreen.defaultRadiusKm;

  static const _sortOptions = <(String, IconData)>[
    ('trusted', Icons.verified_user_rounded),
    ('fastest', Icons.timer_outlined),
    ('price', Icons.payments_outlined),
    ('distance', Icons.place_outlined),
  ];

  String? get _userCountry {
    final raw = PrefUtils().getUserSession()?['country']?.toString().trim();
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Print settings already has the map pin. Nearest shops must use that pin.
  /// Phone GPS is a different place on the simulator and hides Najran shops.
  bool _applyRequestPin() {
    double? read(String key) {
      final raw = widget.request?[key];
      if (raw is num) return raw.toDouble();
      if (raw is String) return double.tryParse(raw.trim());
      return null;
    }

    final lat = read('dropoffLat') ?? read('pinLat') ?? read('lat');
    final lng = read('dropoffLng') ?? read('pinLng') ?? read('lng');
    if (lat == null || lng == null) return false;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;
    final oriented = orientPin(lat, lng);
    _lat = oriented.lat;
    _lng = oriented.lng;
    return true;
  }

  Future<void> _bootstrap({bool useDeviceLocation = false}) async {
    setState(() {
      _locating = true;
      _loading = true;
      _error = null;
    });
    if (!useDeviceLocation && _applyRequestPin()) {
      if (!mounted) return;
      setState(() => _locating = false);
      await _load();
      return;
    }
    final gps = await printAcquireGps();
    if (!mounted) return;
    if (gps != null) {
      _lat = gps.lat;
      _lng = gps.lng;
    }
    setState(() => _locating = false);
    await _load();
  }

  Future<void> _load() async {
    final oriented = orientPin(_lat, _lng);
    _lat = oriented.lat;
    _lng = oriented.lng;
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await _repo.searchShops(
      lat: _lat,
      lng: _lng,
      distance: _radiusKm,
      openNow: _openNow,
      q: _search.text,
      sort: _sort,
      country: _userCountry,
    );
    if (!mounted) return;
    if (result is PrintFailure<List<PrintShopSummary>>) {
      final msg = result.message.trim();
      setState(() {
        _shops = const [];
        _loading = false;
        // Never leave a blank body on empty failure text (S16-01).
        _error = msg.isEmpty ? _emptyNearbyMessage : msg;
      });
      return;
    }
    setState(() {
      _shops = (result as PrintSuccess<List<PrintShopSummary>>).data;
      _loading = false;
      _error = null;
    });
  }

  String get _radiusKmText {
    return _radiusKm == _radiusKm.roundToDouble()
        ? _radiusKm.toInt().toString()
        : _radiusKm.toStringAsFixed(1);
  }

  String _withKm(String key) => key.tr.replaceAll('{km}', _radiusKmText);

  String get _emptyNearbyMessage {
    if (_openNow) {
      return _withKm('msg_print_no_shops_nearby');
    }
    return _withKm('msg_print_no_shops_nearby_filters');
  }

  bool get _isCustomRadius =>
      !PrintShopsScreen.presetRadiiKm.any((km) => (km - _radiusKm).abs() < 0.01);

  Future<void> _pickCustomRadius() async {
    final initial = _radiusKm == _radiusKm.roundToDouble()
        ? _radiusKm.toInt().toString()
        : _radiusKm.toStringAsFixed(1);
    // Stateful dialog owns the TextEditingController so keyboard-dismiss
    // LayoutBuilder rebuilds cannot hit a parent-disposed controller.
    final next = await showDialog<double>(
      context: context,
      builder: (ctx) => _CustomRadiusDialog(initialText: initial),
    );
    if (next == null || !mounted) return;
    if ((next - _radiusKm).abs() < 0.01) return;
    setState(() => _radiusKm = next);
    await _load();
  }

  String get _specsBannerText {
    final raw = widget.request?['spec'];
    if (raw is Map) {
      final spec = PrintSpec.fromJson(raw.cast<String, dynamic>());
      final size = 'lbl_print_size_${spec.sizeId}'.tr;
      final ink = spec.color == 'bw'
          ? 'lbl_print_ink_bw'.tr
          : 'lbl_print_ink_color'.tr;
      final sides = spec.sides == 2
          ? 'lbl_print_sides_double'.tr
          : 'lbl_print_sides_single'.tr;
      final paper = 'lbl_print_paper_${spec.paper}'.tr;
      final fulfillment = widget.request?['fulfillment']?.toString() == 'delivery'
          ? 'lbl_print_deliver_to_me'.tr
          : 'lbl_print_pick_up'.tr;
      final line =
          '$size · ${spec.quantity} · $paper · $sides · $ink · $fulfillment';
      return '${'msg_print_shops_with_specs'.tr}\n$line';
    }
    return 'msg_print_shops_with_specs'.tr;
  }

  Future<void> _chatWithShop(PrintShopSummary shop) async {
    final result = await _repo.openConversation(
      shopId: shop.id,
      body: 'lbl_print_hello_shop'.tr,
    );
    if (!mounted) return;
    if (result is PrintFailure<PrintConversation>) {
      showAppToast(result.message, type: ToastificationType.error);
      return;
    }
    final conversation = (result as PrintSuccess<PrintConversation>).data;
    NavigatorService.pushNamed(
      AppRoutes.printChatScreen,
      arguments: {
        'conversationId': conversation.id,
        'shopId': shop.id,
        'viewer': 'customer',
        'thread': 'customer_shop',
      },
    );
  }

  void _openShop(PrintShopSummary shop) {
    NavigatorService.pushNamed(
      AppRoutes.printShopProfileScreen,
      arguments: {
        'shopId': shop.id,
        'orderId': widget.orderId,
        if (widget.request != null) 'request': widget.request,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PrintScaffold(
      title: 'lbl_print_find_shops'.tr,
      actions: [
        IconButton(
          onPressed: _loading || _locating
              ? null
              : () => _bootstrap(useDeviceLocation: true),
          tooltip: 'lbl_print_use_current_location'.tr,
          icon: const Icon(Icons.my_location_rounded, color: AppDs.printGold),
        ),
      ],
      body: Column(
        children: [
          if (widget.request != null)
            Padding(
              padding: EdgeInsets.fromLTRB(16.h, 8.v, 16.h, 0),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.h),
                decoration: BoxDecoration(
                  color: AppDs.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppDs.printGold.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  _specsBannerText,
                  style: TextStyle(
                    color: AppDs.printGold,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.fSize,
                    height: 1.35,
                  ),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.h, 8.v, 16.h, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    style: const TextStyle(color: Colors.white),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'lbl_print_search_shops_hint'.tr,
                      hintStyle: const TextStyle(
                        color: AppDs.textOnDarkSecondary,
                      ),
                      filled: true,
                      fillColor: AppDs.surfaceRaised,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12.h,
                        vertical: 12.v,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppDs.printGold,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppDs.printGold,
                          width: 1.2,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _load(),
                  ),
                ),
                SizedBox(width: 10.h),
                _OpenNowPill(
                  active: _openNow,
                  onTap: () {
                    setState(() => _openNow = !_openNow);
                    _load();
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: 10.v),
          SizedBox(
            height: 36.v,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16.h),
              children: [
                for (final km in PrintShopsScreen.presetRadiiKm) ...[
                  _DistancePill(
                    label: 'lbl_print_radius_km'.tr.replaceAll(
                      '{km}',
                      km.toInt().toString(),
                    ),
                    selected: !_isCustomRadius && (_radiusKm - km).abs() < 0.01,
                    onTap: () {
                      if ((_radiusKm - km).abs() < 0.01) return;
                      setState(() => _radiusKm = km);
                      _load();
                    },
                  ),
                  SizedBox(width: 8.h),
                ],
                _DistancePill(
                  label: _isCustomRadius
                      ? 'lbl_print_radius_km'.tr.replaceAll(
                          '{km}',
                          _radiusKmText,
                        )
                      : 'lbl_print_radius_custom'.tr,
                  selected: _isCustomRadius,
                  onTap: _pickCustomRadius,
                ),
              ],
            ),
          ),
          SizedBox(height: 10.v),
          SizedBox(
            height: 40.v,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16.h),
              itemCount: _sortOptions.length,
              separatorBuilder: (_, _) => SizedBox(width: 8.h),
              itemBuilder: (context, index) {
                final (sort, icon) = _sortOptions[index];
                final selected = _sort == sort;
                return Material(
                  color: selected ? AppDs.printGold : AppDs.surfaceRaised,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () {
                      if (_sort == sort) return;
                      setState(() => _sort = sort);
                      _load();
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.h,
                        vertical: 8.v,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 16,
                            color: selected ? Colors.black : AppDs.printGold,
                          ),
                          SizedBox(width: 6.h),
                          Text(
                            'lbl_print_sort_$sort'.tr,
                            style: TextStyle(
                              color: selected ? Colors.black : Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.fSize,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 8.v),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading || _locating) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppDs.printGold),
            SizedBox(height: 12.v),
            Text(
              _locating
                  ? 'msg_print_locating'.tr
                  : 'lbl_print_nearest_shops'.tr,
              style: const TextStyle(color: AppDs.textOnDarkSecondary),
            ),
          ],
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              SizedBox(height: 12.v),
              TextButton(
                onPressed: _load,
                child: Text('lbl_retry'.tr),
              ),
            ],
          ),
        ),
      );
    }
    if (_shops.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _emptyNearbyMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, height: 1.4),
              ),
              SizedBox(height: 8.v),
              Text(
                '${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppDs.printGold, height: 1.4),
              ),
              SizedBox(height: 12.v),
              TextButton(
                onPressed: _load,
                child: Text('lbl_retry'.tr),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: AppDs.printGold,
      onRefresh: _load,
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(16.h, 8.v, 16.h, 24.v),
        itemCount: _shops.length,
        separatorBuilder: (_, _) => SizedBox(height: 12.v),
        itemBuilder: (context, index) {
          return _NearestShopCard(
            shop: _shops[index],
            onTap: () => _openShop(_shops[index]),
            onChat: widget.request == null
                ? () => _chatWithShop(_shops[index])
                : null,
          );
        },
      ),
    );
  }
}

class _CustomRadiusDialog extends StatefulWidget {
  const _CustomRadiusDialog({required this.initialText});

  final String initialText;

  @override
  State<_CustomRadiusDialog> createState() => _CustomRadiusDialogState();
}

class _CustomRadiusDialogState extends State<_CustomRadiusDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final raw = double.tryParse(_controller.text.trim());
    if (raw == null || raw <= 0) {
      showAppToast(
        'msg_print_radius_invalid'.tr,
        type: ToastificationType.error,
      );
      return;
    }
    final clamped = raw.clamp(1.0, PrintShopsScreen.maxCustomRadiusKm);
    Navigator.of(context).pop(clamped.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppDs.surfaceRaised,
      title: Text(
        'lbl_print_radius_custom'.tr,
        style: const TextStyle(color: Colors.white),
      ),
      content: TextField(
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        autofocus: true,
        style: const TextStyle(color: Colors.white),
        onSubmitted: (_) => _apply(),
        decoration: InputDecoration(
          hintText: 'lbl_print_radius_custom_hint'.tr,
          hintStyle: const TextStyle(color: AppDs.textOnDarkSecondary),
          suffixText: 'km',
          suffixStyle: const TextStyle(color: AppDs.printGold),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppDs.printGold),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppDs.printGold, width: 1.4),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('lbl_cancel'.tr),
        ),
        TextButton(
          onPressed: _apply,
          child: Text('lbl_apply'.tr),
        ),
      ],
    );
  }
}

class _DistancePill extends StatelessWidget {
  const _DistancePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppDs.printGold : AppDs.surfaceRaised,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.h, vertical: 8.v),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.black : Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12.fSize,
            ),
          ),
        ),
      ),
    );
  }
}

class _OpenNowPill extends StatelessWidget {
  const _OpenNowPill({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppDs.printGold : AppDs.surfaceRaised,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.h, vertical: 12.v),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.circle,
                size: 8,
                color: active ? Colors.black : const Color(0xFF4CAF50),
              ),
              SizedBox(width: 6.h),
              Text(
                'lbl_print_open_now'.tr,
                style: TextStyle(
                  color: active ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.fSize,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NearestShopCard extends StatelessWidget {
  const _NearestShopCard({
    required this.shop,
    required this.onTap,
    this.onChat,
  });

  final PrintShopSummary shop;
  final VoidCallback onTap;
  final VoidCallback? onChat;

  static final _ordersFmt = NumberFormat.decimalPattern();

  String get _distanceLabel {
    final km = shop.distanceKm;
    if (km == null) return '—';
    return '${km.toStringAsFixed(1)} KM';
  }

  String get _distanceInline {
    final km = shop.distanceKm;
    if (km == null) return '';
    return '${km.toStringAsFixed(1)} km';
  }

  String get _initial {
    final name = shop.name.trim();
    if (name.isEmpty) return 'P';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  IconData _serviceIcon(String service) {
    final s = service.toLowerCase();
    if (s.contains('card') || s.contains('business')) {
      return Icons.badge_outlined;
    }
    if (s.contains('banner') || s.contains('poster')) {
      return Icons.flag_outlined;
    }
    if (s.contains('sticker') || s.contains('label')) {
      return Icons.sticky_note_2_outlined;
    }
    if (s.contains('pack') || s.contains('box')) {
      return Icons.inventory_2_outlined;
    }
    if (s.contains('book') || s.contains('magazine')) {
      return Icons.menu_book_outlined;
    }
    return Icons.print_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final levelText = printLocalizedLabel(shop.levelLabel, shop.levelLabelAr);
    final locationBits = [
      if ((shop.district ?? '').trim().isNotEmpty) shop.district!.trim(),
      if (_distanceInline.isNotEmpty) _distanceInline,
    ].join(' · ');
    final services = shop.services.take(4).toList();
    final portfolio = shop.portfolio.take(4).toList();

    return Material(
      color: AppDs.surfaceRaised,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(14.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: (shop.logoUrl ?? '').trim().isNotEmpty
                        ? Image(
                            image: musamiAuthenticatedNetworkImage(
                              shop.logoUrl!.trim(),
                            ),
                            width: 48.adaptSize,
                            height: 48.adaptSize,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _ShopAvatarFallback(
                              initial: _initial,
                              size: 48.adaptSize,
                            ),
                          )
                        : _ShopAvatarFallback(
                            initial: _initial,
                            size: 48.adaptSize,
                          ),
                  ),
                  SizedBox(width: 12.h),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                shop.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15.fSize,
                                ),
                              ),
                            ),
                            if (shop.verified) ...[
                              SizedBox(width: 4.h),
                              Icon(
                                Icons.verified_rounded,
                                color: AppDs.printGold,
                                size: 16.adaptSize,
                              ),
                            ],
                          ],
                        ),
                        if (locationBits.isNotEmpty) ...[
                          SizedBox(height: 4.v),
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 13.adaptSize,
                                color: AppDs.textOnDarkSecondary,
                              ),
                              SizedBox(width: 3.h),
                              Expanded(
                                child: Text(
                                  locationBits,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppDs.textOnDarkSecondary,
                                    fontSize: 12.fSize,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: 8.h),
                  Container(
                    constraints: BoxConstraints(minWidth: 56.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.h,
                      vertical: 8.v,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A2A2A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _distanceLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.fSize,
                        height: 1.1,
                      ),
                    ),
                  ),
                  if (onChat != null)
                    IconButton(
                      tooltip: 'lbl_print_chat'.tr,
                      onPressed: onChat,
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: AppDs.printGold,
                      ),
                    ),
                ],
              ),
              SizedBox(height: 10.v),
              Row(
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    size: 15.adaptSize,
                    color: AppDs.printGold,
                  ),
                  SizedBox(width: 5.h),
                  Expanded(
                    child: Text(
                      levelText.isNotEmpty
                          ? 'Level ${shop.level} / $levelText'
                          : 'Level ${shop.level}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.fSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4.v),
              Row(
                children: [
                  Icon(
                    Icons.military_tech_outlined,
                    size: 15.adaptSize,
                    color: AppDs.printGold,
                  ),
                  SizedBox(width: 5.h),
                  Expanded(
                    child: Text(
                      'msg_print_orders_completed'.tr.replaceAll(
                        '{count}',
                        _ordersFmt.format(shop.completedOrders),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.fSize,
                      ),
                    ),
                  ),
                ],
              ),
              if (services.isNotEmpty) ...[
                SizedBox(height: 10.v),
                Wrap(
                  spacing: 6.h,
                  runSpacing: 6.v,
                  children: [
                    for (final service in services)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.h,
                          vertical: 6.v,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppDs.printGold.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _serviceIcon(service),
                              size: 13,
                              color: AppDs.printGold,
                            ),
                            SizedBox(width: 4.h),
                            Text(
                              service,
                              style: TextStyle(
                                color: AppDs.printGold,
                                fontSize: 11.fSize,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              if (portfolio.isNotEmpty) ...[
                SizedBox(height: 12.v),
                Text(
                  'lbl_print_portfolio'.tr.toUpperCase(),
                  style: TextStyle(
                    color: AppDs.textOnDarkSecondary,
                    fontSize: 10.fSize,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                SizedBox(height: 8.v),
                SizedBox(
                  height: 64.v,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: portfolio.length,
                    separatorBuilder: (_, _) => SizedBox(width: 8.h),
                    itemBuilder: (context, index) {
                      final item = portfolio[index];
                      final url = item.imageUrl?.trim() ?? '';
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 72.h,
                          height: 64.v,
                          child: url.isEmpty
                              ? Container(
                                  color: const Color(0xFF2A2A2A),
                                  child: const Icon(
                                    Icons.image_outlined,
                                    color: Colors.white38,
                                  ),
                                )
                              : Image(
                                  image: musamiAuthenticatedNetworkImage(url),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: const Color(0xFF2A2A2A),
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                      color: Colors.white38,
                                    ),
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopAvatarFallback extends StatelessWidget {
  const _ShopAvatarFallback({
    required this.initial,
    required this.size,
  });

  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppDs.printGold.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppDs.printGold.withValues(alpha: 0.45),
        ),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: AppDs.printGold,
          fontWeight: FontWeight.w800,
          fontSize: 14.fSize,
        ),
      ),
    );
  }
}
