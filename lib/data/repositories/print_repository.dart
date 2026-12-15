import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:musamimuk/core/network/api_client.dart';
import 'package:musamimuk/core/network/api_utils.dart';
import 'package:musamimuk/data/models/print_models.dart';

class PrintRepository {
  PrintRepository({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  /// KYC / portfolio multipart can be several MB over mobile networks.
  /// Do not force Content-Type — Dio must set multipart boundary itself.
  static const _kycUploadTimeout = Duration(minutes: 3);
  static const _kycConnectTimeout = Duration(seconds: 60);

  Options get _kycMultipartOptions => Options(
        connectTimeout: _kycConnectTimeout,
        sendTimeout: _kycUploadTimeout,
        receiveTimeout: _kycUploadTimeout,
        // Must override BaseOptions' application/json (null Content-Type header crashes Dio).
        contentType: 'multipart/form-data',
      );

  Future<PrintResult<PrintOrder>> createJob({
    required int designId,
    required PrintSpec spec,
    int? shopId,
    String? fulfillment,
    String? dropoffAddress,
    double? dropoffLat,
    double? dropoffLng,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/jobs',
        data: {
          'design_id': designId,
          'spec': spec.toJson(),
          if (shopId != null) 'shop_id': shopId,
          if (fulfillment != null) 'fulfillment': fulfillment,
          if (dropoffAddress != null) 'dropoff_address': dropoffAddress,
          if (dropoffLat != null) 'dropoff_lat': dropoffLat,
          if (dropoffLng != null) 'dropoff_lng': dropoffLng,
        },
      ),
    );
  }

  /// Open-pool broadcast to nearby shops (shop_id stays null until a quote is accepted).
  Future<PrintResult<PrintOrder>> broadcastJob({
    required int designId,
    required PrintSpec spec,
    required String fulfillment,
    String? dropoffAddress,
    double? dropoffLat,
    double? dropoffLng,
    double? pinLat,
    double? pinLng,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/jobs/broadcast',
        data: {
          'design_id': designId,
          'spec': spec.toJson(),
          'fulfillment': fulfillment,
          if (dropoffAddress != null) 'dropoff_address': dropoffAddress,
          if (dropoffLat != null) 'dropoff_lat': dropoffLat,
          if (dropoffLng != null) 'dropoff_lng': dropoffLng,
          if (pinLat != null) 'pin_lat': pinLat,
          if (pinLng != null) 'pin_lng': pinLng,
        },
      ),
    );
  }

  Future<PrintResult<List<PrintShopSummary>>> searchShops({
    double? lat,
    double? lng,
    double? distance,
    double? rating,
    double? price,
    bool openNow = false,
    String? q,
    String? sort,
    int? level,
    String? country,
  }) async {
    try {
      final countryTrim = country?.trim() ?? '';
      final response = await _dio.get<Map<String, dynamic>>(
        'print/shops',
        queryParameters: {
          if (lat != null) 'lat': lat,
          if (lng != null) 'lng': lng,
          if (distance != null) 'distance': distance,
          if (rating != null) 'rating': rating,
          if (price != null) 'price': price,
          if (openNow) 'open_now': true,
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (sort != null && sort.trim().isNotEmpty) 'sort': sort.trim(),
          if (level != null) 'level': level,
          if (countryTrim.isNotEmpty) 'country': countryTrim,
        },
      );
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        return PrintFailure(apiExtractMessage(data) ?? 'Unable to load shops.');
      }
      return PrintSuccess(
        apiExtractDataList(data).map(PrintShopSummary.fromJson).toList(),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> shopProfile(int id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('print/shops/$id');
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Shop not found.',
        );
      }
      return PrintSuccess(PrintShopSummary.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintOrder>> startChat({
    required int shopId,
    required int orderId,
    required String body,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/shops/$shopId/chat',
        data: {'order_id': orderId, 'body': body},
      ),
    );
  }

  Future<PrintResult<List<PrintOrder>>> myOrders() {
    return _sendOrderList(() => _dio.get<Map<String, dynamic>>('print/orders'));
  }

  Future<PrintResult<PrintOrder>> order(int id) {
    return _sendOrder(() => _dio.get<Map<String, dynamic>>('print/orders/$id'));
  }

  Future<PrintResult<PrintOrder>> acceptQuote({
    required int orderId,
    required int quoteId,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/quotes/$quoteId/accept',
      ),
    );
  }

  Future<PrintResult<PrintPaySession>> pay({
    required int orderId,
    required String method,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/pay',
        data: {'method': method},
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Payment failed.',
        );
      }
      final meta = apiExtractMetaMap(response.data);
      final stripeRaw = meta?['stripe'];
      return PrintSuccess(
        PrintPaySession(
          order: PrintOrder.fromJson(map),
          stripe: stripeRaw is Map
              ? PrintStripeCheckout.fromJson(stripeRaw.cast<String, dynamic>())
              : null,
        ),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintOrder>> confirmPay({
    required int orderId,
    required String paymentIntentId,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/pay/confirm',
        data: {'payment_intent_id': paymentIntentId},
      ),
    );
  }

  Future<PrintResult<PrintOrder>> cancelOrder(int orderId) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>('print/orders/$orderId/cancel'),
    );
  }

  Future<PrintResult<PrintOrder>> createChangeRequest({
    required int orderId,
    required Map<String, dynamic> spec,
    String? note,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/change-requests',
        data: {
          'spec': spec,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      ),
    );
  }

  Future<PrintResult<PrintOrder>> cancelChangeRequest({
    required int orderId,
    required int changeRequestId,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/change-requests/$changeRequestId/cancel',
      ),
    );
  }

  Future<PrintResult<PrintOrder>> acceptChangeRequest({
    required int orderId,
    required int changeRequestId,
    String? shopNote,
    double? shopTotal,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/change-requests/$changeRequestId/accept',
        data: {
          if (shopNote != null && shopNote.trim().isNotEmpty)
            'shop_note': shopNote.trim(),
          if (shopTotal != null) 'shop_total': shopTotal,
        },
      ),
    );
  }

  Future<PrintResult<PrintOrder>> rejectChangeRequest({
    required int orderId,
    required int changeRequestId,
    required String shopNote,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/change-requests/$changeRequestId/reject',
        data: {'shop_note': shopNote.trim()},
      ),
    );
  }

  Future<PrintResult<PrintPaySession>> payChangeRequest({
    required int orderId,
    required int changeRequestId,
    required String method,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/change-requests/$changeRequestId/pay',
        data: {'method': method},
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Change payment failed.',
        );
      }
      final meta = apiExtractMetaMap(response.data);
      final stripeRaw = meta?['stripe'];
      return PrintSuccess(
        PrintPaySession(
          order: PrintOrder.fromJson(map),
          stripe: stripeRaw is Map
              ? PrintStripeCheckout.fromJson(stripeRaw.cast<String, dynamic>())
              : null,
        ),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintOrder>> confirmChangePay({
    required int orderId,
    required int changeRequestId,
    required String paymentIntentId,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/change-requests/$changeRequestId/pay/confirm',
        data: {'payment_intent_id': paymentIntentId},
      ),
    );
  }

  Future<PrintResult<PrintStripeConnect>> startStripeConnect(
    String kind,
  ) async {
    try {
      final path = kind == 'rider'
          ? 'print/rider/stripe/connect'
          : 'print/shop/stripe/connect';
      final response = await _dio.post<Map<String, dynamic>>(path);
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Unable to start Stripe Connect.',
        );
      }
      return PrintSuccess(PrintStripeConnect.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintStripeConnect>> refreshStripeConnect(
    String kind,
  ) async {
    try {
      final path = kind == 'rider'
          ? 'print/rider/stripe/status'
          : 'print/shop/stripe/status';
      final response = await _dio.get<Map<String, dynamic>>(path);
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ??
              'Unable to refresh Stripe status.',
        );
      }
      return PrintSuccess(PrintStripeConnect.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintOrder>> sendMessage({
    required int orderId,
    String? body,
    String thread = 'customer_shop',
    String? attachmentPath,
    String? attachmentName,
  }) {
    return _sendOrder(() async {
      if (attachmentPath != null && attachmentPath.isNotEmpty) {
        final form = FormData();
        if (body != null && body.trim().isNotEmpty) {
          form.fields.add(MapEntry('body', body.trim()));
        }
        form.fields.add(MapEntry('thread', thread));
        form.files.add(
          MapEntry(
            'attachment',
            await MultipartFile.fromFile(
              attachmentPath,
              filename: attachmentName ?? 'attachment',
            ),
          ),
        );
        return _dio.post<Map<String, dynamic>>(
          'print/orders/$orderId/messages',
          data: form,
          options: _kycMultipartOptions,
        );
      }
      return _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/messages',
        data: {
          if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
          'thread': thread,
        },
      );
    });
  }

  Future<PrintResult<List<PrintConversation>>> conversations() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('print/conversations');
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        return PrintFailure(
          apiExtractMessage(data) ?? 'Unable to load conversations.',
        );
      }
      return PrintSuccess(
        apiExtractDataList(data).map(PrintConversation.fromJson).toList(),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintConversation>> conversation(int id) async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('print/conversations/$id');
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Conversation not found.',
        );
      }
      return PrintSuccess(PrintConversation.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintConversation>> openConversation({
    int? shopId,
    int? customerUserId,
    int? riderUserId,
    int? orderId,
    String? thread,
    String? body,
    String? attachmentPath,
    String? attachmentName,
  }) async {
    try {
      final form = FormData();
      if (shopId != null) form.fields.add(MapEntry('shop_id', '$shopId'));
      if (customerUserId != null) {
        form.fields.add(MapEntry('customer_user_id', '$customerUserId'));
      }
      if (riderUserId != null) {
        form.fields.add(MapEntry('rider_user_id', '$riderUserId'));
      }
      if (orderId != null) form.fields.add(MapEntry('order_id', '$orderId'));
      if (thread != null && thread.isNotEmpty) {
        form.fields.add(MapEntry('thread', thread));
      }
      if (body != null && body.trim().isNotEmpty) {
        form.fields.add(MapEntry('body', body.trim()));
      }
      if (attachmentPath != null && attachmentPath.isNotEmpty) {
        form.files.add(
          MapEntry(
            'attachment',
            await MultipartFile.fromFile(
              attachmentPath,
              filename: attachmentName ?? 'attachment',
            ),
          ),
        );
      }
      final response = await _dio.post<Map<String, dynamic>>(
        'print/conversations',
        data: form,
        options: _kycMultipartOptions,
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Unable to open conversation.',
        );
      }
      return PrintSuccess(PrintConversation.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintConversation>> sendConversationMessage({
    required int conversationId,
    String? body,
    int? orderId,
    int? replyToId,
    String? attachmentPath,
    String? attachmentName,
  }) async {
    try {
      final form = FormData();
      if (body != null && body.trim().isNotEmpty) {
        form.fields.add(MapEntry('body', body.trim()));
      }
      if (orderId != null) form.fields.add(MapEntry('order_id', '$orderId'));
      if (replyToId != null) {
        form.fields.add(MapEntry('reply_to_id', '$replyToId'));
      }
      if (attachmentPath != null && attachmentPath.isNotEmpty) {
        form.files.add(
          MapEntry(
            'attachment',
            await MultipartFile.fromFile(
              attachmentPath,
              filename: attachmentName ?? 'attachment',
            ),
          ),
        );
      }
      final response = await _dio.post<Map<String, dynamic>>(
        'print/conversations/$conversationId/messages',
        data: form,
        options: _kycMultipartOptions,
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Unable to send message.',
        );
      }
      return PrintSuccess(PrintConversation.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintOrder>> proposeDesignerOffer({
    required int orderId,
    required double amount,
    String? note,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/designer-offers',
        data: {
          'amount': amount,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      ),
    );
  }

  Future<PrintResult<PrintOrder>> createCustomOffer({
    required int orderId,
    required double amount,
    required int etaHours,
    required String note,
    int? expiresInHours,
    int? revisionsCount,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/custom-offers',
        data: _customOfferBody(
          amount: amount,
          etaHours: etaHours,
          note: note,
          expiresInHours: expiresInHours,
          revisionsCount: revisionsCount,
        ),
      ),
    );
  }

  Future<PrintResult<PrintOrder>> updateCustomOffer({
    required int orderId,
    required int offerId,
    required double amount,
    required int etaHours,
    required String note,
    int? expiresInHours,
    int? revisionsCount,
  }) {
    return _sendOrder(
      () => _dio.patch<Map<String, dynamic>>(
        'print/orders/$orderId/custom-offers/$offerId',
        data: _customOfferBody(
          amount: amount,
          etaHours: etaHours,
          note: note,
          expiresInHours: expiresInHours,
          revisionsCount: revisionsCount,
        ),
      ),
    );
  }

  Map<String, dynamic> _customOfferBody({
    required double amount,
    required int etaHours,
    required String note,
    int? expiresInHours,
    int? revisionsCount,
  }) {
    return {
      'amount': amount,
      'eta_hours': etaHours,
      'note': note,
      if (expiresInHours != null && expiresInHours > 0)
        'expires_in_hours': expiresInHours,
      if (revisionsCount != null) 'revisions_count': revisionsCount,
    };
  }

  Future<PrintResult<PrintOrder>> withdrawCustomOffer({
    required int orderId,
    required int offerId,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/custom-offers/$offerId/withdraw',
      ),
    );
  }

  Future<PrintResult<PrintOrder>> acceptCustomOffer({
    required int orderId,
    required int offerId,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/custom-offers/$offerId/accept',
      ),
    );
  }

  Future<PrintResult<PrintOrder>> declineCustomOffer({
    required int orderId,
    required int offerId,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/custom-offers/$offerId/decline',
      ),
    );
  }

  Future<PrintResult<PrintOrder>> askCustomOfferChanges({
    required int orderId,
    required int offerId,
    required String note,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/custom-offers/$offerId/ask-changes',
        data: {'note': note},
      ),
    );
  }

  Future<PrintResult<PrintOrder>> createQuote({
    required int orderId,
    String? note,
    double? shopTotal,
    int? etaHours,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/quotes',
        data: {
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          if (shopTotal != null) 'shop_total': shopTotal,
          if (etaHours != null) 'eta_hours': etaHours,
        },
      ),
    );
  }

  Future<PrintResult<PrintOrder>> declineRequest(int orderId) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>('print/orders/$orderId/decline'),
    );
  }

  Future<PrintResult<PrintOrder>> declineQuote({
    required int orderId,
    required int quoteId,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/quotes/$quoteId/decline',
      ),
    );
  }

  Future<PrintResult<PrintOrder>> requestRider(int orderId) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/delivery/request',
      ),
    );
  }

  Future<PrintResult<PrintOrder>> advance({
    required int orderId,
    required String action,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/advance',
        data: {'action': action},
      ),
    );
  }

  Future<PrintResult<PrintShopSummary?>> myShop() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('print/shop/me');
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        return PrintFailure(apiExtractMessage(data) ?? 'Unable to load shop.');
      }
      final map = apiExtractPayloadMap(data);
      if (map == null || map.isEmpty) {
        return PrintSuccess(null);
      }
      return PrintSuccess(PrintShopSummary.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<Map<String, dynamic>>> realtime() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('print/realtime');
      final data = response.data;
      final map = apiExtractPayloadMap(data);
      if (data == null || !apiResponseIsSuccess(data) || map == null) {
        return PrintFailure(
          apiExtractMessage(data) ?? 'Unable to open the live connection.',
        );
      }
      return PrintSuccess(map);
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> registerShop({
    required String name,
    String? nameAr,
    required String ownerName,
    required String phone,
    String? crNumber,
    String? vatNumber,
    String? iban,
    double? lat,
    double? lng,
    String? address,
    String? district,
    String? about,
    List<String>? services,
    Map<String, dynamic>? hours,
    int? responseMins,
    double? startingPrice,
    required List<PrintPickedDoc> documents,
  }) async {
    try {
      final form = FormData();
      form.fields.addAll([
        MapEntry('name', name),
        if (nameAr != null && nameAr.isNotEmpty) MapEntry('name_ar', nameAr),
        MapEntry('owner_name', ownerName),
        MapEntry('phone', phone),
        if (crNumber != null) MapEntry('cr_number', crNumber),
        if (vatNumber != null) MapEntry('vat_number', vatNumber),
        if (iban != null) MapEntry('iban', iban),
        if (lat != null) MapEntry('lat', '$lat'),
        if (lng != null) MapEntry('lng', '$lng'),
        if (address != null) MapEntry('address', address),
        if (district != null) MapEntry('district', district),
        if (about != null) MapEntry('about', about),
        if (responseMins != null) MapEntry('response_mins', '$responseMins'),
        if (startingPrice != null) MapEntry('starting_price', '$startingPrice'),
        if (services != null) MapEntry('services', jsonEncode(services)),
        if (hours != null) MapEntry('hours', jsonEncode(hours)),
      ]);
      for (var i = 0; i < documents.length; i++) {
        final doc = documents[i];
        form.files.add(
          MapEntry(
            'documents[]',
            await MultipartFile.fromFile(doc.path, filename: doc.name),
          ),
        );
        form.fields.add(MapEntry('document_kinds[$i]', doc.kind));
      }
      final response = await _dio.post<Map<String, dynamic>>(
        'print/shop/register',
        data: form,
        options: _kycMultipartOptions,
      );
      return _parseShop(response.data, 'Registration failed.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> updateShop(
    Map<String, dynamic> fields,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        'print/shop/me',
        data: fields,
      );
      return _parseShop(response.data, 'Unable to update shop.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> uploadShopDocuments(
    List<PrintPickedDoc> documents,
  ) async {
    try {
      final form = FormData();
      for (var i = 0; i < documents.length; i++) {
        final doc = documents[i];
        form.files.add(
          MapEntry(
            'documents[]',
            await MultipartFile.fromFile(doc.path, filename: doc.name),
          ),
        );
        form.fields.add(MapEntry('document_kinds[$i]', doc.kind));
      }
      final response = await _dio.post<Map<String, dynamic>>(
        'print/shop/me/documents',
        data: form,
        options: _kycMultipartOptions,
      );
      return _parseShop(response.data, 'Unable to upload documents.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  PrintResult<PrintShopSummary> _parseShop(
    Map<String, dynamic>? data,
    String fallback,
  ) {
    final map = apiExtractPayloadMap(data);
    if (data == null || !apiResponseIsSuccess(data) || map == null) {
      return PrintFailure(apiExtractMessage(data) ?? fallback);
    }
    return PrintSuccess(PrintShopSummary.fromJson(map));
  }

  Future<PrintResult<List<PrintOrder>>> shopOrders() {
    return _sendOrderList(
      () => _dio.get<Map<String, dynamic>>('print/shop/orders'),
    );
  }

  Future<PrintResult<List<PrintNotice>>> notices() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('print/notices');
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        return PrintFailure(
          apiExtractMessage(data) ?? 'Unable to load notices.',
        );
      }
      return PrintSuccess(
        apiExtractDataList(data).map(PrintNotice.fromJson).toList(),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<List<PrintDeliveryArea>>> deliveryAreas() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'print/delivery-areas',
      );
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        // Keep registration usable when the route is missing on older deploys.
        return PrintSuccess(
          List<PrintDeliveryArea>.from(PrintDeliveryArea.seededDefaults),
        );
      }
      final list = apiExtractDataList(
        data,
      ).map(PrintDeliveryArea.fromJson).toList();
      if (list.isEmpty) {
        return PrintSuccess(
          List<PrintDeliveryArea>.from(PrintDeliveryArea.seededDefaults),
        );
      }
      return PrintSuccess(list);
    } on DioException catch (_) {
      return PrintSuccess(
        List<PrintDeliveryArea>.from(PrintDeliveryArea.seededDefaults),
      );
    }
  }

  Future<PrintResult<PrintOrder>> confirmPickup(int orderId) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/pickup/confirm',
      ),
    );
  }

  Future<PrintResult<PrintOrder>> verifyPickup({
    required int orderId,
    required String code,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/pickup/verify',
        data: {'code': code},
      ),
    );
  }

  Future<PrintResult<PrintDeliveryQuote>> previewDelivery({
    required int orderId,
    required String address,
    required double lat,
    required double lng,
  }) {
    return _sendDeliveryQuote(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/delivery',
        data: {'address': address, 'lat': lat, 'lng': lng},
      ),
    );
  }

  Future<PrintResult<PrintDeliveryQuote>> confirmDelivery(int orderId) {
    return _sendDeliveryQuote(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/delivery/confirm',
      ),
      acceptConflict: true,
    );
  }

  Future<PrintResult<PrintDeliveryQuote>> deliveryStatus(int orderId) {
    return _sendDeliveryQuote(
      () => _dio.get<Map<String, dynamic>>('print/orders/$orderId/delivery'),
    );
  }

  Future<PrintResult<PrintOrder>> verifyDeliveryOtp({
    required int orderId,
    required String otp,
  }) {
    return _sendOrder(
      () => _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/delivery/otp',
        data: {'otp': otp},
      ),
    );
  }

  Future<PrintResult<PrintRiderProfile?>> myRider() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('print/rider/me');
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        return PrintFailure(apiExtractMessage(data) ?? 'Unable to load rider.');
      }
      final map = apiExtractPayloadMap(data);
      if (map == null || map.isEmpty) {
        return PrintSuccess(null);
      }
      return PrintSuccess(PrintRiderProfile.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintRiderProfile>> registerRider({
    required String name,
    required String phone,
    String? nationalId,
    String? vehicle,
    String? plate,
    String? iban,
    String? district,
    double? lat,
    double? lng,
    required List<String> areas,
    required List<PrintPickedDoc> documents,
  }) async {
    try {
      final form = FormData();
      form.fields.addAll([
        MapEntry('name', name),
        MapEntry('phone', phone),
        if (nationalId != null) MapEntry('national_id', nationalId),
        if (vehicle != null) MapEntry('vehicle', vehicle),
        if (plate != null) MapEntry('plate', plate),
        if (iban != null) MapEntry('iban', iban),
        if (district != null) MapEntry('district', district),
        if (lat != null) MapEntry('lat', '$lat'),
        if (lng != null) MapEntry('lng', '$lng'),
        MapEntry('areas', jsonEncode(areas)),
      ]);
      for (var i = 0; i < documents.length; i++) {
        final doc = documents[i];
        form.files.add(
          MapEntry(
            'documents[]',
            await MultipartFile.fromFile(doc.path, filename: doc.name),
          ),
        );
        form.fields.add(MapEntry('document_kinds[$i]', doc.kind));
      }
      final response = await _dio.post<Map<String, dynamic>>(
        'print/rider/register',
        data: form,
        options: _kycMultipartOptions,
      );
      return _parseRider(response.data, 'Registration failed.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    } on ArgumentError catch (e) {
      return PrintFailure(e.message?.toString() ?? 'Registration failed.');
    }
  }

  Future<PrintResult<PrintRiderProfile>> updateRider(
    Map<String, dynamic> fields,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        'print/rider/me',
        data: fields,
      );
      return _parseRider(response.data, 'Unable to update rider.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintRiderProfile>> uploadRiderDocuments(
    List<PrintPickedDoc> documents,
  ) async {
    try {
      final form = FormData();
      for (var i = 0; i < documents.length; i++) {
        final doc = documents[i];
        form.files.add(
          MapEntry(
            'documents[]',
            await MultipartFile.fromFile(doc.path, filename: doc.name),
          ),
        );
        form.fields.add(MapEntry('document_kinds[$i]', doc.kind));
      }
      final response = await _dio.post<Map<String, dynamic>>(
        'print/rider/me/documents',
        data: form,
        options: _kycMultipartOptions,
      );
      return _parseRider(response.data, 'Unable to upload documents.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  PrintResult<PrintRiderProfile> _parseRider(
    Map<String, dynamic>? data,
    String fallback,
  ) {
    final map = apiExtractPayloadMap(data);
    if (data == null || !apiResponseIsSuccess(data) || map == null) {
      return PrintFailure(apiExtractMessage(data) ?? fallback);
    }
    return PrintSuccess(PrintRiderProfile.fromJson(map));
  }

  Future<PrintResult<PrintRiderProfile>> setRiderOnline({
    required bool online,
    double? lat,
    double? lng,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'print/rider/online',
        data: {
          'online': online,
          if (lat != null) 'lat': lat,
          if (lng != null) 'lng': lng,
        },
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Unable to update availability.',
        );
      }
      return PrintSuccess(PrintRiderProfile.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<List<PrintDeliveryInfo>>> riderJobs() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('print/rider/jobs');
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        return PrintFailure(apiExtractMessage(data) ?? 'Unable to load jobs.');
      }
      return PrintSuccess(
        apiExtractDataList(data).map(PrintDeliveryInfo.fromJson).toList(),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintDeliveryInfo>> acceptDelivery(int deliveryId) {
    return _sendDelivery(
      () => _dio.post<Map<String, dynamic>>(
        'print/deliveries/$deliveryId/accept',
      ),
    );
  }

  Future<PrintResult<PrintDeliveryInfo>> advanceDelivery({
    required int deliveryId,
    required String action,
    String? code,
  }) {
    return _sendDelivery(
      () => _dio.post<Map<String, dynamic>>(
        'print/deliveries/$deliveryId/advance',
        data: {
          'action': action,
          if (code != null && code.trim().isNotEmpty) 'code': code.trim(),
        },
      ),
    );
  }

  Future<PrintResult<PrintReview>> submitReview({
    required int orderId,
    required String target,
    required Map<String, int> scores,
    String? comment,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/reviews',
        data: {
          'target': target,
          'scores': scores,
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        },
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Review failed.',
        );
      }
      return PrintSuccess(PrintReview.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<List<PrintReview>>> shopReviews(int shopId) {
    return _sendReviews('print/shops/$shopId/reviews');
  }

  Future<PrintResult<List<PrintReview>>> riderReviews(int riderId) {
    return _sendReviews('print/riders/$riderId/reviews');
  }

  Future<PrintResult<PrintReputation>> myReputation() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'print/me/reputation',
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Unable to load reputation.',
        );
      }
      return PrintSuccess(PrintReputation.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintEarnings>> shopEarnings() {
    return _sendEarnings('print/shop/earnings');
  }

  Future<PrintResult<PrintEarnings>> riderEarnings() {
    return _sendEarnings('print/rider/earnings');
  }

  Future<PrintResult<PrintEarnings>> withdrawShop({
    double? amount,
    String method = 'iban',
    String? destination,
  }) {
    return _sendWithdraw(
      'print/shop/withdraw',
      amount: amount,
      method: method,
      destination: destination,
    );
  }

  Future<PrintResult<PrintEarnings>> withdrawRider({
    double? amount,
    String method = 'iban',
    String? destination,
  }) {
    return _sendWithdraw(
      'print/rider/withdraw',
      amount: amount,
      method: method,
      destination: destination,
    );
  }

  Future<PrintResult<PrintDispute>> createDispute({
    required int orderId,
    required String issue,
    String? evidence,
    List<String> evidenceImagePaths = const [],
  }) async {
    try {
      final form = FormData();
      form.fields.add(MapEntry('issue', issue));
      if (evidence != null && evidence.trim().isNotEmpty) {
        form.fields.add(MapEntry('evidence', evidence.trim()));
      }
      for (final path in evidenceImagePaths) {
        form.files.add(
          MapEntry(
            'evidence_images[]',
            await MultipartFile.fromFile(path, filename: path.split('/').last),
          ),
        );
      }
      final response = await _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/disputes',
        data: form,
        options: _kycMultipartOptions,
      );
      return _parseDispute(response.data, 'Unable to open dispute.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> uploadShopLogo({
    required String imagePath,
  }) async {
    try {
      final form = FormData();
      form.files.add(
        MapEntry(
          'image',
          await MultipartFile.fromFile(
            imagePath,
            filename: imagePath.split('/').last,
          ),
        ),
      );
      final response = await _dio.post<Map<String, dynamic>>(
        'print/shop/me/logo',
        data: form,
        options: _kycMultipartOptions,
      );
      return _parseShop(response.data, 'Unable to update shop logo.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> deleteShopLogo() async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        'print/shop/me/logo',
      );
      return _parseShop(response.data, 'Unable to remove shop logo.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> addShopPortfolio({
    required String imagePath,
    String? title,
  }) async {
    try {
      final form = FormData();
      if (title != null && title.trim().isNotEmpty) {
        form.fields.add(MapEntry('title', title.trim()));
      }
      form.files.add(
        MapEntry(
          'image',
          await MultipartFile.fromFile(
            imagePath,
            filename: imagePath.split('/').last,
          ),
        ),
      );
      final response = await _dio.post<Map<String, dynamic>>(
        'print/shop/me/portfolio',
        data: form,
        options: _kycMultipartOptions,
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Unable to upload portfolio.',
        );
      }
      return PrintSuccess(PrintShopSummary.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> replaceShopPortfolio({
    required int itemId,
    required String imagePath,
    String? title,
  }) async {
    try {
      final form = FormData();
      if (title != null && title.trim().isNotEmpty) {
        form.fields.add(MapEntry('title', title.trim()));
      }
      form.files.add(
        MapEntry(
          'image',
          await MultipartFile.fromFile(
            imagePath,
            filename: imagePath.split('/').last,
          ),
        ),
      );
      final response = await _dio.post<Map<String, dynamic>>(
        'print/shop/me/portfolio/$itemId',
        data: form,
        options: _kycMultipartOptions,
      );
      return _parseShop(response.data, 'Unable to update portfolio photo.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintShopSummary>> deleteShopPortfolio(int itemId) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        'print/shop/me/portfolio/$itemId',
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ??
              'Unable to remove portfolio item.',
        );
      }
      return PrintSuccess(PrintShopSummary.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintDispute>> replyDispute({
    required int orderId,
    required String body,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'print/orders/$orderId/disputes/reply',
        data: {'body': body},
      );
      return _parseDispute(response.data, 'Unable to reply to dispute.');
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintEarnings>> _sendEarnings(String path) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(path);
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Unable to load earnings.',
        );
      }
      return PrintSuccess(PrintEarnings.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintEarnings>> _sendWithdraw(
    String path, {
    double? amount,
    required String method,
    String? destination,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: {
          if (amount != null) 'amount': amount,
          'method': method,
          if (destination != null && destination.trim().isNotEmpty)
            'destination': destination.trim(),
        },
      );
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Withdrawal failed.',
        );
      }
      final wallet = map['wallet'];
      return PrintSuccess(
        PrintEarnings.fromJson(
          wallet is Map ? wallet.cast<String, dynamic>() : map,
        ),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  PrintResult<PrintDispute> _parseDispute(
    Map<String, dynamic>? data,
    String fallback,
  ) {
    final map = apiExtractPayloadMap(data);
    if (data == null || !apiResponseIsSuccess(data) || map == null) {
      return PrintFailure(apiExtractMessage(data) ?? fallback);
    }
    return PrintSuccess(PrintDispute.fromJson(map));
  }

  Future<PrintResult<List<PrintReview>>> _sendReviews(String path) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(path);
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        return PrintFailure(
          apiExtractMessage(data) ?? 'Unable to load reviews.',
        );
      }
      final map = apiExtractPayloadMap(data);
      final raw = map?['reviews'] ?? apiExtractDataList(data);
      final list = raw is List ? raw : const [];
      return PrintSuccess(
        list
            .whereType<Map>()
            .map((e) => PrintReview.fromJson(e.cast<String, dynamic>()))
            .toList(),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintOrder>> _sendOrder(
    Future<Response<Map<String, dynamic>>> Function() request,
  ) async {
    try {
      final response = await request();
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Print request failed.',
        );
      }
      return PrintSuccess(PrintOrder.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    } catch (_) {
      return PrintFailure('Unable to open this order.');
    }
  }

  Future<PrintResult<List<PrintOrder>>> _sendOrderList(
    Future<Response<Map<String, dynamic>>> Function() request,
  ) async {
    try {
      final response = await request();
      final data = response.data;
      if (data == null || !apiResponseIsSuccess(data)) {
        return PrintFailure(
          apiExtractMessage(data) ?? 'Unable to load orders.',
        );
      }
      return PrintSuccess(
        apiExtractDataList(data).map(PrintOrder.fromJson).toList(),
      );
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  Future<PrintResult<PrintDeliveryQuote>> _sendDeliveryQuote(
    Future<Response<Map<String, dynamic>>> Function() request, {
    bool acceptConflict = false,
  }) async {
    try {
      final response = await request();
      return _parseDeliveryQuote(response.data);
    } on DioException catch (e) {
      if (acceptConflict && e.response?.statusCode == 409) {
        final parsed = _parseDeliveryQuote(e.response?.data);
        if (parsed is PrintSuccess<PrintDeliveryQuote>) {
          return parsed;
        }
      }
      return PrintFailure(apiMessageFromDioException(e));
    }
  }

  PrintResult<PrintDeliveryQuote> _parseDeliveryQuote(
    Map<String, dynamic>? data,
  ) {
    final map = apiExtractPayloadMap(data);
    if (data == null || map == null) {
      return PrintFailure(
        apiExtractMessage(data) ?? 'Delivery request failed.',
      );
    }
    return PrintSuccess(PrintDeliveryQuote.fromJson(map));
  }

  Future<PrintResult<PrintDeliveryInfo>> _sendDelivery(
    Future<Response<Map<String, dynamic>>> Function() request,
  ) async {
    try {
      final response = await request();
      final map = apiExtractPayloadMap(response.data);
      if (response.data == null ||
          !apiResponseIsSuccess(response.data!) ||
          map == null) {
        return PrintFailure(
          apiExtractMessage(response.data) ?? 'Delivery request failed.',
        );
      }
      return PrintSuccess(PrintDeliveryInfo.fromJson(map));
    } on DioException catch (e) {
      return PrintFailure(apiMessageFromDioException(e));
    }
  }
}
