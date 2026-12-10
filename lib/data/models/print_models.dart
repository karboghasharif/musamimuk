import 'print_kyc.dart';

export 'print_kyc.dart' show PrintDocument, PrintKyc, PrintPickedDoc;

class PrintSpec {
  const PrintSpec({
    this.sizeId = 'a4',
    this.customWmm,
    this.customHmm,
    this.quantity = 100,
    this.sides = 1,
    this.color = 'color',
    this.paper = '80gsm',
    this.finishing = const [],
    this.notes,
  });

  final String sizeId;
  final int? customWmm;
  final int? customHmm;
  final int quantity;
  final int sides;
  final String color;
  final String paper;
  final List<String> finishing;

  /// Free-text instructions from the designer to the shop (stored inside spec JSON).
  final String? notes;

  Map<String, dynamic> toJson() => {
    'sizeId': sizeId,
    'customWmm': customWmm,
    'customHmm': customHmm,
    'quantity': quantity,
    'sides': sides,
    'color': color,
    'paper': paper,
    'finishing': finishing,
    if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
  };

  factory PrintSpec.fromJson(Map<String, dynamic> json) {
    final finishing = json['finishing'];
    final notes = json['notes']?.toString() ?? json['note']?.toString();
    return PrintSpec(
      sizeId: json['sizeId']?.toString() ?? json['size_id']?.toString() ?? 'a4',
      customWmm: _asInt(json['customWmm'] ?? json['custom_wmm']),
      customHmm: _asInt(json['customHmm'] ?? json['custom_hmm']),
      quantity: _asInt(json['quantity']) ?? 100,
      sides: _asInt(json['sides']) ?? 1,
      color: json['color']?.toString() ?? 'color',
      paper: json['paper']?.toString() ?? '80gsm',
      finishing: finishing is List
          ? finishing.map((e) => e.toString()).toList()
          : const [],
      notes: (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null,
    );
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}

class PrintShopSummary {
  const PrintShopSummary({
    required this.id,
    required this.name,
    this.nameAr,
    this.ownerName,
    this.phone,
    this.status = 'pending',
    this.verified = false,
    this.lat,
    this.lng,
    this.address,
    this.district,
    this.about,
    this.logoUrl,
    this.crNumber,
    this.vatNumber,
    this.iban,
    this.services = const [],
    this.hours = const {},
    this.rating = 0,
    this.reviewCount = 0,
    this.completedOrders = 0,
    this.level = 1,
    this.responseMins = 30,
    this.startingPrice = 0,
    this.trustScore = 0,
    this.distanceKm,
    this.openNow = false,
    this.reviewNote,
    this.kycReviewRequired = false,
    this.documents = const [],
    this.portfolio = const [],
    this.levelLabel,
    this.levelLabelAr,
    this.levelProgress,
  });

  final int id;
  final String name;
  final String? nameAr;
  final String? ownerName;
  final String? phone;
  final String status;
  final bool verified;
  final double? lat;
  final double? lng;
  final String? address;
  final String? district;
  final String? about;
  final String? logoUrl;
  final String? crNumber;
  final String? vatNumber;
  final String? iban;
  final List<String> services;
  final Map<String, dynamic> hours;
  final double rating;
  final int reviewCount;
  final int completedOrders;
  final int level;
  final int responseMins;
  final double startingPrice;
  final double trustScore;
  final double? distanceKm;
  final bool openNow;
  final String? reviewNote;
  final bool kycReviewRequired;
  final List<PrintDocument> documents;
  final List<PrintPortfolioItem> portfolio;
  final String? levelLabel;
  final String? levelLabelAr;
  final PrintLevelProgress? levelProgress;

  bool get canOperate => status == 'verified' || status == 'active';

  bool get needsKycAction =>
      status == 'needs_info' || status == 'pending' || kycReviewRequired;

  factory PrintShopSummary.fromJson(Map<String, dynamic> json) {
    final services = json['services'];
    final hours = json['hours'];
    final docs = json['documents'];
    final portfolio = json['portfolio'];
    return PrintShopSummary(
      id: PrintSpec._asInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      nameAr: json['name_ar']?.toString(),
      ownerName: json['owner_name']?.toString(),
      phone: json['phone']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      verified: json['verified'] == true,
      lat: _asDouble(json['lat']),
      lng: _asDouble(json['lng']),
      address: json['address']?.toString(),
      district: json['district']?.toString(),
      about: json['about']?.toString(),
      logoUrl: json['logo_url']?.toString() ??
          json['image_url']?.toString() ??
          json['avatar_url']?.toString(),
      crNumber: json['cr_number']?.toString(),
      vatNumber: json['vat_number']?.toString(),
      iban: json['iban']?.toString(),
      services: services is List
          ? services.map((e) => e.toString()).toList()
          : const [],
      hours: hours is Map ? hours.cast<String, dynamic>() : const {},
      rating: _asDouble(json['rating']) ?? 0,
      reviewCount: PrintSpec._asInt(json['review_count']) ?? 0,
      completedOrders: PrintSpec._asInt(json['completed_orders']) ?? 0,
      level: PrintSpec._asInt(json['level']) ?? 1,
      responseMins: PrintSpec._asInt(json['response_mins']) ?? 30,
      startingPrice: _asDouble(json['starting_price']) ?? 0,
      trustScore: _asDouble(json['trust_score']) ?? 0,
      distanceKm: _asDouble(json['distance_km']),
      openNow: json['open_now'] == true,
      reviewNote: json['review_note']?.toString(),
      kycReviewRequired: json['kyc_review_required'] == true,
      documents: docs is List
          ? docs
              .whereType<Map>()
              .map((e) => PrintDocument.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [],
      portfolio: portfolio is List
          ? portfolio
              .whereType<Map>()
              .map(
                (e) => PrintPortfolioItem.fromJson(e.cast<String, dynamic>()),
              )
              .toList()
          : const [],
      levelLabel: json['level_label']?.toString(),
      levelLabelAr: json['level_label_ar']?.toString(),
      levelProgress: json['level_progress'] is Map
          ? PrintLevelProgress.fromJson(
              (json['level_progress'] as Map).cast<String, dynamic>(),
            )
          : null,
    );
  }

  static double? _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}

class PrintPortfolioItem {
  const PrintPortfolioItem({
    required this.id,
    required this.title,
    this.imageUrl,
  });

  final int id;
  final String title;
  final String? imageUrl;

  factory PrintPortfolioItem.fromJson(Map<String, dynamic> json) {
    return PrintPortfolioItem(
      id: PrintSpec._asInt(json['id']) ?? 0,
      title: json['title']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
    );
  }
}

class PrintQuote {
  const PrintQuote({
    required this.id,
    required this.subtotal,
    required this.finishingTotal,
    required this.total,
    required this.etaHours,
    this.shopId,
    this.shopName,
    this.shopNameAr,
    this.shopTotal,
    this.note,
    this.status = 'offered',
    this.currency = 'SAR',
  });

  final int id;
  final int? shopId;
  final String? shopName;
  final String? shopNameAr;
  final double subtotal;
  final double finishingTotal;
  final double total;
  final double? shopTotal;
  final int etaHours;
  final String? note;
  final String status;
  final String currency;

  String get displayShopName {
    final en = (shopName ?? '').trim();
    final ar = (shopNameAr ?? '').trim();
    return en.isNotEmpty ? en : ar;
  }

  factory PrintQuote.fromJson(Map<String, dynamic> json) {
    return PrintQuote(
      id: PrintSpec._asInt(json['id']) ?? 0,
      shopId: PrintSpec._asInt(json['shop_id']),
      shopName: json['shop_name']?.toString(),
      shopNameAr: json['shop_name_ar']?.toString(),
      subtotal: PrintShopSummary._asDouble(json['subtotal']) ?? 0,
      finishingTotal: PrintShopSummary._asDouble(json['finishing_total']) ?? 0,
      total: PrintShopSummary._asDouble(json['total']) ?? 0,
      shopTotal: PrintShopSummary._asDouble(json['shop_total']),
      etaHours: PrintSpec._asInt(json['eta_hours']) ?? 0,
      note: json['note']?.toString(),
      status: json['status']?.toString() ?? 'offered',
      currency: json['currency']?.toString() ?? 'SAR',
    );
  }
}

class PrintPaymentInfo {
  const PrintPaymentInfo({
    required this.amount,
    required this.method,
    required this.status,
    this.protectedAt,
    this.releasedAt,
    this.availableAt,
    this.shopNet,
    this.riderNet,
    this.holdDaysLeft,
    this.spendable = false,
  });

  final double amount;
  final String method;
  final String status;
  final String? protectedAt;
  final String? releasedAt;
  final String? availableAt;
  final double? shopNet;
  final double? riderNet;
  final int? holdDaysLeft;
  final bool spendable;

  factory PrintPaymentInfo.fromJson(Map<String, dynamic> json) {
    return PrintPaymentInfo(
      amount: PrintShopSummary._asDouble(json['amount']) ?? 0,
      method: json['method']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      protectedAt: json['protected_at']?.toString(),
      releasedAt: json['released_at']?.toString(),
      availableAt: json['available_at']?.toString(),
      shopNet: PrintShopSummary._asDouble(json['shop_net']),
      riderNet: PrintShopSummary._asDouble(json['rider_net']),
      holdDaysLeft: PrintSpec._asInt(json['hold_days_left']),
      spendable: json['spendable'] == true,
    );
  }
}

class PrintChatAttachment {
  const PrintChatAttachment({
    this.name,
    this.mime,
    this.size,
    this.url,
  });

  final String? name;
  final String? mime;
  final int? size;
  final String? url;

  bool get isImage {
    final m = (mime ?? '').toLowerCase();
    final n = (name ?? '').toLowerCase();
    return m.startsWith('image/') ||
        n.endsWith('.jpg') ||
        n.endsWith('.jpeg') ||
        n.endsWith('.png') ||
        n.endsWith('.webp') ||
        n.endsWith('.gif');
  }

  factory PrintChatAttachment.fromJson(Map<String, dynamic> json) {
    return PrintChatAttachment(
      name: json['name']?.toString(),
      mime: json['mime']?.toString(),
      size: PrintSpec._asInt(json['size']),
      url: json['url']?.toString(),
    );
  }
}

class PrintChatMessage {
  const PrintChatMessage({
    required this.id,
    required this.from,
    required this.body,
    this.quoteId,
    this.changeRequestId,
    this.meta,
    this.thread = 'customer_shop',
    this.conversationId,
    this.orderId,
    this.attachment,
    this.createdAt,
  });

  final int id;
  final String from;
  final String body;
  final int? quoteId;
  final int? changeRequestId;
  final Map<String, dynamic>? meta;
  final String thread;
  final int? conversationId;
  final int? orderId;
  final PrintChatAttachment? attachment;
  final String? createdAt;

  bool get isChangeRequestCard =>
      (meta?['type']?.toString() == 'order_change_request') ||
      changeRequestId != null;

  bool get isDesignerOffer => meta?['type']?.toString() == 'designer_offer';

  bool get isCustomOffer => meta?['type']?.toString() == 'custom_offer';

  double? get offerAmount => PrintShopSummary._asDouble(meta?['amount']);

  Map<String, dynamic>? get replyTo {
    final raw = meta?['reply_to'];
    if (raw is Map) return raw.cast<String, dynamic>();
    return null;
  }

  String? get changeRequestStatus =>
      meta?['status']?.toString() ??
      (isChangeRequestCard ? null : null);

  factory PrintChatMessage.fromJson(Map<String, dynamic> json) {
    final rawAttachment = json['attachment'];
    final rawMeta = json['meta'];
    return PrintChatMessage(
      id: PrintSpec._asInt(json['id']) ?? 0,
      from: json['from']?.toString() ?? 'system',
      body: json['body']?.toString() ?? '',
      quoteId: PrintSpec._asInt(json['quote_id']),
      changeRequestId: PrintSpec._asInt(
        json['change_request_id'] ??
            (rawMeta is Map ? rawMeta['change_request_id'] : null),
      ),
      meta: rawMeta is Map
          ? rawMeta.cast<String, dynamic>()
          : null,
      thread: json['thread']?.toString() ?? 'customer_shop',
      conversationId: PrintSpec._asInt(json['conversation_id']),
      orderId: PrintSpec._asInt(json['order_id']),
      attachment: rawAttachment is Map
          ? PrintChatAttachment.fromJson(rawAttachment.cast<String, dynamic>())
          : null,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class PrintChangeRequest {
  const PrintChangeRequest({
    required this.id,
    required this.status,
    this.previousSpec,
    this.requestedSpec,
    this.previousAmount,
    this.proposedAmount,
    this.deltaAmount,
    this.designerNote,
    this.shopNote,
    this.expiresAt,
    this.createdAt,
    this.decidedAt,
    this.paymentId,
    this.messageId,
  });

  final int id;
  final String status;
  final PrintSpec? previousSpec;
  final PrintSpec? requestedSpec;
  final double? previousAmount;
  final double? proposedAmount;
  final double? deltaAmount;
  final String? designerNote;
  final String? shopNote;
  final String? expiresAt;
  final String? createdAt;
  final String? decidedAt;
  final int? paymentId;
  final int? messageId;

  bool get isOpen =>
      status == 'pending' || status == 'awaiting_customer_payment';

  bool get needsCustomerPayment => status == 'awaiting_customer_payment';

  factory PrintChangeRequest.fromJson(Map<String, dynamic> json) {
    final prev = json['previous_spec'];
    final next = json['requested_spec'];
    return PrintChangeRequest(
      id: PrintSpec._asInt(json['id']) ?? 0,
      status: json['status']?.toString() ?? 'pending',
      previousSpec: prev is Map
          ? PrintSpec.fromJson(prev.cast<String, dynamic>())
          : null,
      requestedSpec: next is Map
          ? PrintSpec.fromJson(next.cast<String, dynamic>())
          : null,
      previousAmount: PrintShopSummary._asDouble(json['previous_amount']),
      proposedAmount: PrintShopSummary._asDouble(json['proposed_amount']),
      deltaAmount: PrintShopSummary._asDouble(json['delta_amount']),
      designerNote: json['designer_note']?.toString(),
      shopNote: json['shop_note']?.toString(),
      expiresAt: json['expires_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      decidedAt: json['decided_at']?.toString(),
      paymentId: PrintSpec._asInt(json['payment_id']),
      messageId: PrintSpec._asInt(json['message_id']),
    );
  }
}

class PrintConversation {
  const PrintConversation({
    required this.id,
    required this.kind,
    this.shopId,
    this.customerUserId,
    this.riderUserId,
    this.lastOrderId,
    this.lastOrderNumber,
    this.lastBody,
    this.lastMessageAt,
    this.peerName,
    this.peerRole,
    this.shopName,
    this.messages = const [],
  });

  final int id;
  final String kind;
  final int? shopId;
  final int? customerUserId;
  final int? riderUserId;
  final int? lastOrderId;
  final String? lastOrderNumber;
  final String? lastBody;
  final String? lastMessageAt;
  final String? peerName;
  final String? peerRole;
  final String? shopName;
  final List<PrintChatMessage> messages;

  factory PrintConversation.fromJson(Map<String, dynamic> json) {
    final peer = json['peer'];
    final shop = json['shop'];
    final messages = json['messages'];
    return PrintConversation(
      id: PrintSpec._asInt(json['id']) ?? 0,
      kind: json['kind']?.toString() ?? 'customer_shop',
      shopId: PrintSpec._asInt(json['shop_id']),
      customerUserId: PrintSpec._asInt(json['customer_user_id']),
      riderUserId: PrintSpec._asInt(json['rider_user_id']),
      lastOrderId: PrintSpec._asInt(json['last_order_id']),
      lastOrderNumber: json['last_order_number']?.toString(),
      lastBody: json['last_body']?.toString(),
      lastMessageAt: json['last_message_at']?.toString(),
      peerName: peer is Map ? peer['name']?.toString() : null,
      peerRole: peer is Map ? peer['role']?.toString() : null,
      shopName: shop is Map ? shop['name']?.toString() : null,
      messages: messages is List
          ? messages
              .whereType<Map>()
              .map((e) => PrintChatMessage.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [],
    );
  }
}

class PrintTimelineEvent {
  const PrintTimelineEvent({
    required this.title,
    this.detail,
    required this.status,
    this.at,
  });

  final String title;
  final String? detail;
  final String status;
  final String? at;

  factory PrintTimelineEvent.fromJson(Map<String, dynamic> json) {
    return PrintTimelineEvent(
      title: json['title']?.toString() ?? '',
      detail: json['detail']?.toString(),
      status: json['status']?.toString() ?? '',
      at: json['at']?.toString(),
    );
  }
}

class PrintOrder {
  const PrintOrder({
    required this.id,
    required this.number,
    required this.pickupCode,
    required this.status,
    this.designId,
    this.shopId,
    this.spec,
    this.shop,
    this.quotes = const [],
    this.payment,
    this.messages = const [],
    this.timeline = const [],
    this.nextAction,
    this.canCancel = false,
    this.readyForPickup = false,
    this.currency = 'SAR',
    this.fulfillment,
    this.printSubtotal,
    this.deliveryFee,
    this.total,
    this.delivery,
    this.pendingReviews = const [],
    this.dispute,
    this.systemTotal,
    this.designName,
    this.designFile,
    this.printFileUrl,
    this.customerName,
    this.dropoffAddress,
    this.conversationId,
    this.riderConversationId,
    this.hasPendingChangeRequest = false,
    this.activeChangeRequest,
    this.shopRing,
    this.activeCustomOffer,
  });

  final int id;
  final int number;
  final String pickupCode;
  final String status;
  final int? designId;
  final int? shopId;
  final PrintSpec? spec;
  final PrintShopSummary? shop;
  final List<PrintQuote> quotes;
  final PrintPaymentInfo? payment;
  final List<PrintChatMessage> messages;
  final List<PrintTimelineEvent> timeline;
  final String? nextAction;
  final bool canCancel;
  final bool readyForPickup;
  final String currency;
  final String? fulfillment;
  final double? printSubtotal;
  final double? deliveryFee;
  final double? total;
  final PrintDeliveryInfo? delivery;
  final List<PrintPendingReview> pendingReviews;
  final PrintDispute? dispute;
  final double? systemTotal;
  final String? designName;
  final String? designFile;
  final String? printFileUrl;
  final String? customerName;
  final String? dropoffAddress;
  final int? conversationId;
  final int? riderConversationId;
  final bool hasPendingChangeRequest;
  final PrintChangeRequest? activeChangeRequest;

  /// Set only for the shop that still owes a quote. Null once they respond.
  final PrintShopRing? shopRing;

  /// Shop offer still waiting on the designer. Null once it is closed.
  final PrintCustomOffer? activeCustomOffer;

  String? get designDownloadUrl {
    final printUrl = printFileUrl?.trim();
    if (printUrl != null && printUrl.isNotEmpty) return printUrl;
    final designUrl = designFile?.trim();
    if (designUrl != null && designUrl.isNotEmpty) return designUrl;
    return null;
  }

  bool get canRequestChange {
    const allowed = {
      'accepted',
      'printing',
      'print_complete',
      'quality_check',
    };
    return shopId != null &&
        allowed.contains(status) &&
        !hasPendingChangeRequest &&
        activeChangeRequest == null &&
        (dispute == null ||
            (dispute!.status != 'open' && dispute!.status != 'shop_replied'));
  }

  PrintQuote? get offeredQuote {
    for (final quote in quotes) {
      if (quote.status == 'offered') return quote;
    }
    return null;
  }

  List<PrintQuote> get offeredQuotes =>
      quotes.where((q) => q.status == 'offered').toList(growable: false);

  factory PrintOrder.fromJson(Map<String, dynamic> json) {
    final spec = json['spec'];
    final shop = json['shop'];
    final quotes = json['quotes'];
    final messages = json['messages'];
    final timeline = json['timeline'];
    final payment = json['payment'];
    final pending = json['pending_reviews'];
    final design = json['design'];
    final customer = json['customer'];
    final systemQuote = json['system_quote'];
    final dropoff = json['dropoff'];
    return PrintOrder(
      id: PrintSpec._asInt(json['id']) ?? 0,
      number: PrintSpec._asInt(json['number']) ?? 0,
      pickupCode: json['pickup_code']?.toString() ?? '',
      status: json['status']?.toString() ?? 'quote',
      designId: PrintSpec._asInt(json['design_id']),
      shopId: PrintSpec._asInt(json['shop_id']),
      spec: spec is Map
          ? PrintSpec.fromJson(spec.cast<String, dynamic>())
          : null,
      shop: shop is Map
          ? PrintShopSummary.fromJson(shop.cast<String, dynamic>())
          : null,
      quotes: quotes is List
          ? quotes
                .whereType<Map>()
                .map((e) => PrintQuote.fromJson(e.cast<String, dynamic>()))
                .toList()
          : const [],
      payment: payment is Map
          ? PrintPaymentInfo.fromJson(payment.cast<String, dynamic>())
          : null,
      messages: messages is List
          ? messages
                .whereType<Map>()
                .map((e) => PrintChatMessage.fromJson(e.cast<String, dynamic>()))
                .toList()
          : const [],
      timeline: timeline is List
          ? timeline
                .whereType<Map>()
                .map(
                  (e) => PrintTimelineEvent.fromJson(e.cast<String, dynamic>()),
                )
                .toList()
          : const [],
      nextAction: json['next_action']?.toString(),
      canCancel: json['can_cancel'] == true,
      readyForPickup: json['ready_for_pickup'] == true,
      currency: json['currency']?.toString() ?? 'SAR',
      fulfillment: json['fulfillment']?.toString(),
      printSubtotal: PrintShopSummary._asDouble(json['print_subtotal']),
      deliveryFee: PrintShopSummary._asDouble(json['delivery_fee']),
      total: PrintShopSummary._asDouble(json['total']),
      delivery: json['delivery'] is Map
          ? PrintDeliveryInfo.fromJson(
              (json['delivery'] as Map).cast<String, dynamic>(),
            )
          : null,
      pendingReviews: pending is List
          ? pending
                .whereType<Map>()
                .map(
                  (e) => PrintPendingReview.fromJson(
                    e.cast<String, dynamic>(),
                  ),
                )
                .toList()
          : const [],
      dispute: json['dispute'] is Map
          ? PrintDispute.fromJson(
              (json['dispute'] as Map).cast<String, dynamic>(),
            )
          : null,
      systemTotal: systemQuote is Map
          ? PrintShopSummary._asDouble(systemQuote['total'])
          : null,
      designName: design is Map ? design['name']?.toString() : null,
      designFile: design is Map
          ? (design['file_url'] ?? design['file_path'])?.toString()
          : null,
      printFileUrl: json['print_file_url']?.toString() ??
          (design is Map ? design['file_url']?.toString() : null),
      customerName: customer is Map ? customer['name']?.toString() : null,
      dropoffAddress: dropoff is Map ? dropoff['address']?.toString() : null,
      conversationId: PrintSpec._asInt(json['conversation_id']),
      riderConversationId: PrintSpec._asInt(json['rider_conversation_id']),
      hasPendingChangeRequest: json['has_pending_change_request'] == true ||
          json['active_change_request'] is Map,
      activeChangeRequest: json['active_change_request'] is Map
          ? PrintChangeRequest.fromJson(
              (json['active_change_request'] as Map).cast<String, dynamic>(),
            )
          : null,
      shopRing: json['shop_ring'] is Map
          ? PrintShopRing.fromJson(
              (json['shop_ring'] as Map).cast<String, dynamic>(),
            )
          : null,
      activeCustomOffer: json['active_custom_offer'] is Map
          ? PrintCustomOffer.fromJson(
              (json['active_custom_offer'] as Map).cast<String, dynamic>(),
            )
          : null,
    );
  }
}

/// Shop → designer custom offer. Payment still goes through the accepted quote.
class PrintCustomOffer {
  const PrintCustomOffer({
    required this.id,
    required this.amount,
    required this.etaHours,
    required this.status,
    this.note,
    this.revisionsCount,
    this.expiresAt,
    this.changeNote,
    this.currency = 'SAR',
  });

  final int id;
  final double amount;
  final int etaHours;
  final String status;
  final String? note;
  final int? revisionsCount;
  final String? expiresAt;
  final String? changeNote;
  final String currency;

  bool get isOpen => status == 'pending' || status == 'needs_changes';

  factory PrintCustomOffer.fromJson(Map<String, dynamic> json) {
    return PrintCustomOffer(
      id: PrintSpec._asInt(json['id'] ?? json['offer_id']) ?? 0,
      amount: PrintShopSummary._asDouble(json['amount']) ?? 0,
      etaHours: PrintSpec._asInt(json['eta_hours']) ?? 0,
      status: json['status']?.toString() ?? 'pending',
      note: json['note']?.toString(),
      revisionsCount: PrintSpec._asInt(json['revisions_count']),
      expiresAt: json['expires_at']?.toString(),
      changeNote: json['change_note']?.toString(),
      currency: json['currency']?.toString() ?? 'SAR',
    );
  }
}

/// Server cue for the shop ringtone. Present only while that shop must respond.
class PrintShopRing {
  const PrintShopRing({
    required this.action,
    required this.orderId,
    required this.shopId,
    required this.orderNumber,
    required this.intervalSeconds,
    required this.maxRepeats,
    required this.maxSeconds,
    required this.startedAt,
    this.serverRepeat = false,
  });

  final String action;
  final int orderId;
  final int shopId;
  final int orderNumber;
  final int intervalSeconds;
  final int maxRepeats;
  final int maxSeconds;
  final DateTime? startedAt;

  /// True when the API queue resends the alert after the app is closed.
  final bool serverRepeat;

  factory PrintShopRing.fromJson(Map<String, dynamic> json) {
    return PrintShopRing(
      action: json['action']?.toString() ?? '',
      orderId: PrintSpec._asInt(json['order_id']) ?? 0,
      shopId: PrintSpec._asInt(json['shop_id']) ?? 0,
      orderNumber: PrintSpec._asInt(json['order_number']) ?? 0,
      intervalSeconds: PrintSpec._asInt(json['interval_seconds']) ?? 8,
      maxRepeats: PrintSpec._asInt(json['max_repeats']) ?? 1,
      maxSeconds: PrintSpec._asInt(json['max_seconds']) ?? 360,
      startedAt: DateTime.tryParse(json['started_at']?.toString() ?? ''),
      serverRepeat: json['server_repeat'] == true ||
          json['server_repeat']?.toString() == '1',
    );
  }
}

class PrintDeliveryInfo {
  const PrintDeliveryInfo({
    required this.id,
    required this.status,
    this.orderId,
    this.riderId,
    this.address,
    this.fee = 0,
    this.expectedEarning = 0,
    this.distanceKm = 0,
    this.customerLat,
    this.customerLng,
    this.riderLat,
    this.riderLng,
    this.arrivedShopAt,
    this.arrivedCustomerAt,
    this.areaCode,
    this.riderName,
    this.riderPhone,
    this.pickupCode,
    this.orderStatus,
    this.shopName,
    this.otp,
  });

  final int id;
  final String status;
  final int? orderId;
  final int? riderId;
  final String? address;
  final double fee;
  final double expectedEarning;
  final double distanceKm;
  final double? customerLat;
  final double? customerLng;
  final double? riderLat;
  final double? riderLng;
  final String? arrivedShopAt;
  final String? arrivedCustomerAt;
  final String? areaCode;
  final String? riderName;
  final String? riderPhone;
  final String? pickupCode;
  final String? orderStatus;
  final String? shopName;
  /// Customer-only 4-digit delivery OTP (not the order number).
  final String? otp;

  factory PrintDeliveryInfo.fromJson(Map<String, dynamic> json) {
    final area = json['area'];
    final rider = json['rider'];
    final order = json['order'];
    final shop = order is Map ? order['shop'] : null;
    final otpRaw = json['otp']?.toString().trim();
    return PrintDeliveryInfo(
      id: PrintSpec._asInt(json['id']) ?? 0,
      status: json['status']?.toString() ?? 'requested',
      orderId: PrintSpec._asInt(json['order_id'] ?? (order is Map ? order['id'] : null)),
      riderId: PrintSpec._asInt(json['rider_id']),
      address: json['address']?.toString(),
      fee: PrintShopSummary._asDouble(json['fee']) ?? 0,
      expectedEarning: PrintShopSummary._asDouble(json['expected_earning']) ?? 0,
      distanceKm: PrintShopSummary._asDouble(json['distance_km']) ?? 0,
      customerLat: PrintShopSummary._asDouble(json['customer_lat']),
      customerLng: PrintShopSummary._asDouble(json['customer_lng']),
      riderLat: PrintShopSummary._asDouble(json['rider_lat']),
      riderLng: PrintShopSummary._asDouble(json['rider_lng']),
      arrivedShopAt: json['arrived_shop_at']?.toString(),
      arrivedCustomerAt: json['arrived_customer_at']?.toString(),
      areaCode: area is Map ? area['code']?.toString() : null,
      riderName: rider is Map ? rider['name']?.toString() : null,
      riderPhone: rider is Map ? rider['phone']?.toString() : null,
      pickupCode: order is Map ? order['pickup_code']?.toString() : null,
      orderStatus: order is Map ? order['status']?.toString() : null,
      shopName: shop is Map ? shop['name']?.toString() : null,
      otp: (otpRaw != null && otpRaw.isNotEmpty) ? otpRaw : null,
    );
  }
}

class PrintDeliveryQuote {
  const PrintDeliveryQuote({
    required this.printSubtotal,
    required this.deliveryFee,
    required this.total,
    this.distanceKm,
    this.areaCode,
    this.assigned = false,
    this.otp,
    this.delivery,
    this.order,
    this.currency = 'SAR',
  });

  final double printSubtotal;
  final double deliveryFee;
  final double total;
  final double? distanceKm;
  final String? areaCode;
  final bool assigned;
  final String? otp;
  final PrintDeliveryInfo? delivery;
  final PrintOrder? order;
  final String currency;

  factory PrintDeliveryQuote.fromJson(Map<String, dynamic> json) {
    final area = json['area'];
    final order = json['order'];
    final delivery = json['delivery'];
    return PrintDeliveryQuote(
      printSubtotal: PrintShopSummary._asDouble(json['print_subtotal']) ?? 0,
      deliveryFee: PrintShopSummary._asDouble(json['delivery_fee']) ?? 0,
      total: PrintShopSummary._asDouble(json['total']) ?? 0,
      distanceKm: PrintShopSummary._asDouble(json['distance_km']),
      areaCode: area is Map ? area['code']?.toString() : null,
      assigned: json['assigned'] == true,
      otp: json['otp']?.toString(),
      delivery: delivery is Map
          ? PrintDeliveryInfo.fromJson(delivery.cast<String, dynamic>())
          : null,
      order: order is Map
          ? PrintOrder.fromJson(order.cast<String, dynamic>())
          : null,
      currency: json['currency']?.toString() ?? 'SAR',
    );
  }
}

class PrintRiderProfile {
  const PrintRiderProfile({
    required this.id,
    required this.name,
    required this.phone,
    this.status = 'pending',
    this.online = false,
    this.vehicle,
    this.plate,
    this.iban,
    this.nationalId,
    this.district,
    this.lat,
    this.lng,
    this.areas = const [],
    this.reviewNote,
    this.kycReviewRequired = false,
    this.documents = const [],
    this.completedDeliveries = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.level = 1,
    this.levelLabel,
    this.levelLabelAr,
    this.levelProgress,
  });

  final int id;
  final String name;
  final String phone;
  final String status;
  final bool online;
  final String? vehicle;
  final String? plate;
  final String? iban;
  final String? nationalId;
  final String? district;
  final double? lat;
  final double? lng;
  final List<String> areas;
  final String? reviewNote;
  final bool kycReviewRequired;
  final List<PrintDocument> documents;
  final int completedDeliveries;
  final double rating;
  final int reviewCount;
  final int level;
  final String? levelLabel;
  final String? levelLabelAr;
  final PrintLevelProgress? levelProgress;

  bool get isApproved => status == 'approved';

  bool get needsKycAction =>
      status == 'needs_info' || status == 'pending' || kycReviewRequired;

  factory PrintRiderProfile.fromJson(Map<String, dynamic> json) {
    final areas = json['areas'];
    final docs = json['documents'];
    return PrintRiderProfile(
      id: PrintSpec._asInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      online: json['online'] == true,
      vehicle: json['vehicle']?.toString(),
      plate: json['plate']?.toString(),
      iban: json['iban']?.toString(),
      nationalId: json['national_id']?.toString(),
      district: json['district']?.toString(),
      lat: PrintShopSummary._asDouble(json['lat']),
      lng: PrintShopSummary._asDouble(json['lng']),
      areas: areas is List ? areas.map((e) => e.toString()).toList() : const [],
      reviewNote: json['review_note']?.toString(),
      kycReviewRequired: json['kyc_review_required'] == true,
      documents: docs is List
          ? docs
              .whereType<Map>()
              .map((e) => PrintDocument.fromJson(e.cast<String, dynamic>()))
              .toList()
          : const [],
      completedDeliveries: PrintSpec._asInt(json['completed_deliveries']) ?? 0,
      rating: PrintShopSummary._asDouble(json['rating']) ?? 0,
      reviewCount: PrintSpec._asInt(json['review_count']) ?? 0,
      level: PrintSpec._asInt(json['level']) ?? 1,
      levelLabel: json['level_label']?.toString(),
      levelLabelAr: json['level_label_ar']?.toString(),
      levelProgress: json['level_progress'] is Map
          ? PrintLevelProgress.fromJson(
              (json['level_progress'] as Map).cast<String, dynamic>(),
            )
          : null,
    );
  }
}

class PrintNotice {
  const PrintNotice({
    required this.id,
    required this.title,
    required this.body,
    this.read = false,
    this.href,
  });

  final int id;
  final String title;
  final String body;
  final bool read;
  final String? href;

  factory PrintNotice.fromJson(Map<String, dynamic> json) {
    return PrintNotice(
      id: PrintSpec._asInt(json['id']) ?? 0,
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      read: json['read'] == true,
      href: json['href']?.toString(),
    );
  }
}

class PrintLevelProgress {
  const PrintLevelProgress({
    this.level = 1,
    this.label,
    this.labelAr,
    this.hint,
    this.completedOrders = 0,
    this.rating = 0,
  });

  final int level;
  final String? label;
  final String? labelAr;
  final String? hint;
  final int completedOrders;
  final double rating;

  factory PrintLevelProgress.fromJson(Map<String, dynamic> json) {
    return PrintLevelProgress(
      level: PrintSpec._asInt(json['level']) ?? 1,
      label: json['label']?.toString(),
      labelAr: json['label_ar']?.toString(),
      hint: json['hint']?.toString(),
      completedOrders: PrintSpec._asInt(json['completed_orders']) ?? 0,
      rating: PrintShopSummary._asDouble(json['rating']) ?? 0,
    );
  }
}

class PrintPendingReview {
  const PrintPendingReview({
    required this.target,
    this.targetId,
    this.submitted = false,
  });

  final String target;
  final int? targetId;
  final bool submitted;

  factory PrintPendingReview.fromJson(Map<String, dynamic> json) {
    return PrintPendingReview(
      target: json['target']?.toString() ?? '',
      targetId: PrintSpec._asInt(json['target_id']),
      submitted: json['submitted'] == true,
    );
  }
}

class PrintReview {
  const PrintReview({
    required this.id,
    required this.targetType,
    this.scores = const {},
    this.overall = 0,
    this.comment,
    this.verified = true,
    this.createdAt,
  });

  final int id;
  final String targetType;
  final Map<String, dynamic> scores;
  final double overall;
  final String? comment;
  final bool verified;
  final String? createdAt;

  factory PrintReview.fromJson(Map<String, dynamic> json) {
    final scores = json['scores'];
    return PrintReview(
      id: PrintSpec._asInt(json['id']) ?? 0,
      targetType: json['target_type']?.toString() ?? '',
      scores: scores is Map ? scores.cast<String, dynamic>() : const {},
      overall: PrintShopSummary._asDouble(json['overall']) ?? 0,
      comment: json['comment']?.toString(),
      verified: json['verified'] != false,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class PrintReputation {
  const PrintReputation({
    this.rating = 0,
    this.reviewCount = 0,
    this.communication = 0,
    this.payment = 0,
    this.professionalism = 0,
    this.wouldWorkAgain = 0,
    this.completedOrders = 0,
  });

  final double rating;
  final int reviewCount;
  final double communication;
  final double payment;
  final double professionalism;
  final double wouldWorkAgain;
  final int completedOrders;

  factory PrintReputation.fromJson(Map<String, dynamic> json) {
    return PrintReputation(
      rating: PrintShopSummary._asDouble(json['rating']) ?? 0,
      reviewCount: PrintSpec._asInt(json['review_count']) ?? 0,
      communication: PrintShopSummary._asDouble(json['communication']) ?? 0,
      payment: PrintShopSummary._asDouble(json['payment']) ?? 0,
      professionalism: PrintShopSummary._asDouble(json['professionalism']) ?? 0,
      wouldWorkAgain: PrintShopSummary._asDouble(json['would_work_again']) ?? 0,
      completedOrders: PrintSpec._asInt(json['completed_orders']) ?? 0,
    );
  }
}

class PrintDispute {
  const PrintDispute({
    required this.id,
    required this.orderId,
    required this.issue,
    this.evidence,
    this.evidenceImages = const [],
    this.shopReply,
    this.status = 'open',
    this.resolution,
    this.refundAmount,
    this.createdAt,
  });

  final int id;
  final int orderId;
  final String issue;
  final String? evidence;
  final List<String> evidenceImages;
  final String? shopReply;
  final String status;
  final String? resolution;
  final double? refundAmount;
  final String? createdAt;

  bool get isOpen => status == 'open' || status == 'shop_replied';

  factory PrintDispute.fromJson(Map<String, dynamic> json) {
    final images = json['evidence_images'];
    return PrintDispute(
      id: PrintSpec._asInt(json['id']) ?? 0,
      orderId: PrintSpec._asInt(json['order_id']) ?? 0,
      issue: json['issue']?.toString() ?? '',
      evidence: json['evidence']?.toString(),
      evidenceImages: images is List
          ? images
                .map((e) {
                  if (e is Map) return e['url']?.toString() ?? '';
                  return e.toString();
                })
                .where((e) => e.isNotEmpty)
                .toList()
          : const [],
      shopReply: json['shop_reply']?.toString(),
      status: json['status']?.toString() ?? 'open',
      resolution: json['resolution']?.toString(),
      refundAmount: PrintShopSummary._asDouble(json['refund_amount']),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class PrintPayoutRecord {
  const PrintPayoutRecord({
    required this.id,
    required this.kind,
    required this.amount,
    required this.method,
    required this.status,
    this.destination,
    this.sentAt,
  });

  final int id;
  final String kind;
  final double amount;
  final String method;
  final String status;
  final String? destination;
  final String? sentAt;

  factory PrintPayoutRecord.fromJson(Map<String, dynamic> json) {
    return PrintPayoutRecord(
      id: PrintSpec._asInt(json['id']) ?? 0,
      kind: json['kind']?.toString() ?? '',
      amount: PrintShopSummary._asDouble(json['amount']) ?? 0,
      method: json['method']?.toString() ?? 'iban',
      status: json['status']?.toString() ?? 'processing',
      destination: json['destination']?.toString(),
      sentAt: json['sent_at']?.toString(),
    );
  }
}

class PrintStripeCheckout {
  const PrintStripeCheckout({
    required this.mode,
    this.publishableKey,
    this.paymentIntentId,
    this.clientSecret,
    this.status,
    this.currency,
    this.amount,
    this.message,
  });

  final String mode;
  final String? publishableKey;
  final String? paymentIntentId;
  final String? clientSecret;
  final String? status;
  final String? currency;
  final double? amount;
  final String? message;

  bool get isSimulated => mode == 'simulated';
  bool get needsClientPayment =>
      mode == 'payment_intent' &&
      clientSecret != null &&
      clientSecret!.isNotEmpty &&
      status != 'succeeded' &&
      status != 'already_protected';

  factory PrintStripeCheckout.fromJson(Map<String, dynamic> json) {
    return PrintStripeCheckout(
      mode: json['mode']?.toString() ?? 'simulated',
      publishableKey: json['publishable_key']?.toString(),
      paymentIntentId: json['payment_intent_id']?.toString(),
      clientSecret: json['client_secret']?.toString(),
      status: json['status']?.toString(),
      currency: json['currency']?.toString(),
      amount: PrintShopSummary._asDouble(json['amount']),
      message: json['message']?.toString(),
    );
  }
}

class PrintPaySession {
  const PrintPaySession({required this.order, this.stripe});

  final PrintOrder order;
  final PrintStripeCheckout? stripe;
}

class PrintStripeConnect {
  const PrintStripeConnect({
    required this.mode,
    this.accountId,
    this.onboardingComplete = false,
    this.payoutsEnabled = false,
    this.required = false,
    this.url,
  });

  final String mode;
  final String? accountId;
  final bool onboardingComplete;
  final bool payoutsEnabled;
  final bool required;
  final String? url;

  factory PrintStripeConnect.fromJson(Map<String, dynamic> json) {
    return PrintStripeConnect(
      mode: json['mode']?.toString() ?? 'simulated',
      accountId: json['account_id']?.toString(),
      onboardingComplete: json['onboarding_complete'] == true,
      payoutsEnabled: json['payouts_enabled'] == true,
      required: json['required'] == true,
      url: json['url']?.toString(),
    );
  }
}

class PrintEarnings {
  const PrintEarnings({
    this.kind = 'shop',
    this.available = 0,
    this.protectedBalance = 0,
    this.locked = 0,
    this.pendingDays,
    this.minWithdraw = 20,
    this.iban,
    this.currency = 'SAR',
    this.payouts = const [],
    this.stripe,
  });

  final String kind;
  final double available;
  final double protectedBalance;
  final double locked;
  final int? pendingDays;
  final double minWithdraw;
  final String? iban;
  final String currency;
  final List<PrintPayoutRecord> payouts;
  final PrintStripeConnect? stripe;

  factory PrintEarnings.fromJson(Map<String, dynamic> json) {
    final payouts = json['payouts'];
    final stripe = json['stripe'];
    return PrintEarnings(
      kind: json['kind']?.toString() ?? 'shop',
      available: PrintShopSummary._asDouble(json['available']) ?? 0,
      protectedBalance: PrintShopSummary._asDouble(json['protected']) ?? 0,
      locked: PrintShopSummary._asDouble(json['locked']) ?? 0,
      pendingDays: PrintSpec._asInt(json['pending_days']),
      minWithdraw: PrintShopSummary._asDouble(json['min_withdraw']) ?? 20,
      iban: json['iban']?.toString(),
      currency: json['currency']?.toString() ?? 'SAR',
      payouts: payouts is List
          ? payouts
                .whereType<Map>()
                .map(
                  (e) => PrintPayoutRecord.fromJson(
                    e.cast<String, dynamic>(),
                  ),
                )
                .toList()
          : const [],
      stripe: stripe is Map
          ? PrintStripeConnect.fromJson(stripe.cast<String, dynamic>())
          : null,
    );
  }
}

class PrintDeliveryArea {
  const PrintDeliveryArea({
    required this.id,
    required this.code,
    required this.minKm,
    required this.maxKm,
    required this.fee,
    this.currency = 'SAR',
  });

  final int id;
  final String code;
  final double minKm;
  final double maxKm;
  final double fee;
  final String currency;

  String get label =>
      '$code · ${minKm.toStringAsFixed(0)}–${maxKm.toStringAsFixed(0)} km · $fee $currency';

  /// Seeded defaults matching API migration `delivery_areas` (A–D).
  /// Used when `GET print/delivery-areas` is unavailable (e.g. prod not deployed).
  static const List<PrintDeliveryArea> seededDefaults = [
    PrintDeliveryArea(id: 1, code: 'A', minKm: 0, maxKm: 5, fee: 10),
    PrintDeliveryArea(id: 2, code: 'B', minKm: 5, maxKm: 10, fee: 15),
    PrintDeliveryArea(id: 3, code: 'C', minKm: 10, maxKm: 20, fee: 20),
    PrintDeliveryArea(id: 4, code: 'D', minKm: 20, maxKm: 30, fee: 25),
  ];

  factory PrintDeliveryArea.fromJson(Map<String, dynamic> json) {
    return PrintDeliveryArea(
      id: PrintSpec._asInt(json['id']) ?? 0,
      code: json['code']?.toString() ?? '',
      minKm: PrintShopSummary._asDouble(json['min_km']) ?? 0,
      maxKm: PrintShopSummary._asDouble(json['max_km']) ?? 0,
      fee: PrintShopSummary._asDouble(json['fee']) ?? 0,
      currency: json['currency']?.toString() ?? 'SAR',
    );
  }
}

sealed class PrintResult<T> {}

class PrintSuccess<T> extends PrintResult<T> {
  PrintSuccess(this.data);
  final T data;
}

class PrintFailure<T> extends PrintResult<T> {
  PrintFailure(this.message);
  final String message;
}
