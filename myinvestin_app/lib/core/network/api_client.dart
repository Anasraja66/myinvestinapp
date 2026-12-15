import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../features/ai_finder/models/ai_analysis_report.dart';
import '../../features/auth/models/user_profile.dart';
import '../../features/enquiries/models/inquiry_lead.dart';
import '../../features/notifications/models/app_notification.dart';
import '../../features/profile/models/subscription_plan.dart';
import '../../features/properties/models/property_item.dart';
import '../config/api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  String baseUrl;
  String? authToken;

  ApiClient({String? baseUrl, this.authToken})
      : baseUrl = baseUrl ?? ApiConfig.defaultBaseUrl;

  Uri _uri(String path, [Map<String, String>? query]) {
    final cleanBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$cleanBase$cleanPath').replace(queryParameters: query);
  }

  Map<String, String> _headers({bool jsonBody = true}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (jsonBody) h['Content-Type'] = 'application/json';
    if (authToken != null && authToken!.isNotEmpty) {
      h['Authorization'] = 'Bearer $authToken';
    }
    return h;
  }

  dynamic _decode(http.Response res) {
    final body = res.body.isEmpty ? null : jsonDecode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final detail = body is Map ? (body['detail'] ?? body['message']) : null;
    throw ApiException(
      res.statusCode,
      detail?.toString() ?? 'Request failed (${res.statusCode})',
    );
  }

  Future<({String token, UserProfile user})> login({
    required String email,
    required String password,
  }) async {
    final res = await http
        .post(
          _uri('/api/auth/login'),
          headers: _headers(),
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 12));
    final data = _decode(res) as Map<String, dynamic>;
    return (
      token: '${data['access_token'] ?? ''}',
      user: UserProfile.fromJson((data['user'] as Map<String, dynamic>?) ?? data),
    );
  }

  Future<({String token, UserProfile user})> register({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
  }) async {
    final res = await http
        .post(
          _uri('/api/auth/register'),
          headers: _headers(),
          body: jsonEncode({
            'email': email,
            'password': password,
            'name': name,
            'phone': phone,
            'role': role,
          }),
        )
        .timeout(const Duration(seconds: 12));
    final data = _decode(res) as Map<String, dynamic>;
    return (
      token: '${data['access_token'] ?? ''}',
      user: UserProfile.fromJson((data['user'] as Map<String, dynamic>?) ?? data),
    );
  }

  Future<UserProfile> getMe() async {
    final res = await http
        .get(_uri('/api/auth/me'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    return UserProfile.fromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<UserProfile> updateUser(
    String userId,
    Map<String, dynamic> payload,
  ) async {
    final res = await http
        .put(
          _uri('/api/users/$userId'),
          headers: _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 12));
    return UserProfile.fromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await http
        .post(
          _uri('/api/auth/change-password'),
          headers: _headers(),
          body: jsonEncode({
            'current_password': currentPassword,
            'new_password': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 12));
    _decode(res);
  }

  Future<({bool emailSent, String message})> forgotPassword(
      String email) async {
    final res = await http
        .post(
          _uri('/api/auth/forgot-password'),
          headers: _headers(),
          body: jsonEncode({'email': email}),
        )
        .timeout(const Duration(seconds: 12));
    final data = _decode(res) as Map<String, dynamic>;
    return (
      emailSent: data['email_sent'] == true,
      message: '${data['message'] ?? 'Reset request sent.'}',
    );
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final res = await http
        .post(
          _uri('/api/auth/reset-password'),
          headers: _headers(),
          body: jsonEncode({
            'email': email,
            'code': code,
            'new_password': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 12));
    _decode(res);
  }

  Future<void> deleteAccount(String password) async {
    final res = await http
        .post(
          _uri('/api/auth/delete-account'),
          headers: _headers(),
          body: jsonEncode({'password': password}),
        )
        .timeout(const Duration(seconds: 12));
    _decode(res);
  }

  Future<({int total, List<PropertyItem> items})> fetchProperties({
    String? listingIntent,
    String? city,
    String? propertyType,
    int? minBedrooms,
    double? minPrice,
    double? maxPrice,
    String sortBy = 'newest',
    int skip = 0,
    int limit = 20,
  }) async {
    final q = <String, String>{
      'skip': '$skip',
      'limit': '$limit',
      'sort_by': sortBy,
    };
    if (listingIntent != null && listingIntent.isNotEmpty) {
      q['listing_intent'] = listingIntent;
    }
    if (city != null && city.trim().isNotEmpty) q['city'] = city.trim();
    if (propertyType != null && propertyType.isNotEmpty && propertyType != 'All') {
      q['property_type'] = propertyType;
    }
    if (minBedrooms != null && minBedrooms > 0) q['min_bedrooms'] = '$minBedrooms';
    if (minPrice != null) q['min_price'] = '${minPrice.round()}';
    if (maxPrice != null) q['max_price'] = '${maxPrice.round()}';

    final res = await http
        .get(_uri('/api/properties/', q), headers: _headers())
        .timeout(const Duration(seconds: 12));
    final data = _decode(res) as Map<String, dynamic>;
    final rawItems = (data['items'] as List?) ?? const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map((m) => PropertyItem.fromJson(m, baseUrl: baseUrl))
        .toList();
    return (total: (data['total'] as num?)?.toInt() ?? items.length, items: items);
  }

  Future<PropertyItem> fetchPropertyDetail(int id) async {
    final res = await http
        .get(_uri('/api/properties/$id'), headers: _headers())
        .timeout(const Duration(seconds: 12));
    return PropertyItem.fromJson(
      _decode(res) as Map<String, dynamic>,
      baseUrl: baseUrl,
    );
  }

  Future<List<PropertyItem>> fetchMyListings() async {
    final res = await http
        .get(_uri('/api/properties/my-listings'), headers: _headers())
        .timeout(const Duration(seconds: 12));
    final list = (_decode(res) as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((m) => PropertyItem.fromJson(m, baseUrl: baseUrl))
        .toList();
  }

  Future<({double latitude, double longitude, String city})> lookupPostcode(
    String postcode,
  ) async {
    final res = await http
        .get(_uri('/api/postcode', {'postcode': postcode}), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final data = _decode(res) as Map<String, dynamic>;
    return (
      latitude: (data['latitude'] as num?)?.toDouble() ?? 51.5072,
      longitude: (data['longitude'] as num?)?.toDouble() ?? -0.1276,
      city: '${data['city'] ?? 'London'}',
    );
  }

  Future<PropertyItem> createProperty(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          _uri('/api/properties'),
          headers: _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    return PropertyItem.fromJson(
      _decode(res) as Map<String, dynamic>,
      baseUrl: baseUrl,
    );
  }

  Future<PropertyItem> updateProperty(
    int propertyId,
    Map<String, dynamic> payload,
  ) async {
    final res = await http
        .put(
          _uri('/api/properties/$propertyId'),
          headers: _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 12));
    return PropertyItem.fromJson(
      _decode(res) as Map<String, dynamic>,
      baseUrl: baseUrl,
    );
  }

  Future<void> deleteProperty(int propertyId) async {
    final res = await http
        .delete(_uri('/api/properties/$propertyId'), headers: _headers())
        .timeout(const Duration(seconds: 12));
    _decode(res);
  }

  Future<void> uploadPropertyImages(int propertyId, List<String> filePaths) async {
    if (filePaths.isEmpty) return;
    final req = http.MultipartRequest(
      'POST',
      _uri('/api/properties/$propertyId/images'),
    );
    if (authToken != null && authToken!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $authToken';
    }
    for (final p in filePaths) {
      req.files.add(await http.MultipartFile.fromPath('files', p));
    }
    final streamed = await req.send().timeout(const Duration(seconds: 25));
    _decode(await http.Response.fromStream(streamed));
  }

  Future<String> uploadListingEvidence(int propertyId, String filePath) async {
    final req = http.MultipartRequest('POST', _uri('/api/listing-evidence'));
    if (authToken != null && authToken!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $authToken';
    }
    req.fields['property_id'] = '$propertyId';
    req.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await req.send().timeout(const Duration(seconds: 25));
    final data = _decode(await http.Response.fromStream(streamed)) as Map<String, dynamic>;
    return '${data['reference'] ?? 'RECEIVED'}';
  }

  Future<AiAnalysisReport> analyzeLinkOrPostcode(String query) async {
    final res = await http
        .post(
          _uri('/api/analyze-link'),
          headers: _headers(),
          body: jsonEncode({'url': query}),
        )
        .timeout(const Duration(seconds: 20));
    return AiAnalysisReport.fromJson(
      _decode(res) as Map<String, dynamic>,
      baseUrl: baseUrl,
    );
  }

  Future<List<PropertyItem>> fetchSavedProperties() async {
    final res = await http
        .get(_uri('/api/saved-properties'), headers: _headers())
        .timeout(const Duration(seconds: 12));
    final list = (_decode(res) as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((m) => PropertyItem.fromJson(m, baseUrl: baseUrl))
        .toList();
  }

  Future<void> saveProperty(int propertyId) async {
    final res = await http
        .post(
          _uri('/api/saved-properties'),
          headers: _headers(),
          body: jsonEncode({'property_id': propertyId}),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> unsaveProperty(int propertyId) async {
    final res = await http
        .delete(_uri('/api/saved-properties/$propertyId'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<String> submitInquiry({
    required int propertyId,
    required String buyerName,
    required String buyerPhone,
    String? buyerEmail,
    required String message,
  }) async {
    final res = await http
        .post(
          _uri('/api/inquiries/guest'),
          headers: _headers(),
          body: jsonEncode({
            'property_id': propertyId,
            'buyer_name': buyerName,
            'buyer_phone': buyerPhone,
            'buyer_email': buyerEmail,
            'message': message,
            'contact_preference': 'call',
          }),
        )
        .timeout(const Duration(seconds: 12));
    final data = _decode(res) as Map<String, dynamic>;
    return '${data['lead_id'] ?? 'SUBMITTED'}';
  }

  Future<List<InquiryLead>> fetchMyLeads() async {
    final res = await http
        .get(_uri('/api/inquiries/my-leads'), headers: _headers())
        .timeout(const Duration(seconds: 12));
    final list = (_decode(res) as List?) ?? const [];
    return list.whereType<Map<String, dynamic>>().map(InquiryLead.fromJson).toList();
  }

  Future<String> reportListing(int propertyId, String reason) async {
    final res = await http
        .post(
          _uri('/api/reports'),
          headers: _headers(),
          body: jsonEncode({'property_id': propertyId, 'reason': reason}),
        )
        .timeout(const Duration(seconds: 10));
    final data = _decode(res) as Map<String, dynamic>;
    return '${data['reference'] ?? 'REPORTED'}';
  }

  Future<List<AppNotificationItem>> fetchNotifications() async {
    final res = await http
        .get(_uri('/api/notifications'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = (_decode(res) as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AppNotificationItem.fromJson)
        .toList();
  }

  Future<void> markAllNotificationsRead() async {
    final res = await http
        .patch(_uri('/api/notifications/read-all'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> markNotificationRead(int notifId) async {
    final res = await http
        .patch(_uri('/api/notifications/$notifId/read'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<List<SubscriptionPlan>> fetchSubscriptionCatalog() async {
    final res = await http
        .get(_uri('/api/stripe/catalog'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = (_decode(res) as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(SubscriptionPlan.fromJson)
        .toList();
  }

  Future<String> createStripeCheckout(String planId) async {
    final res = await http
        .post(
          _uri('/api/stripe/checkout'),
          headers: _headers(),
          body: jsonEncode({'plan_id': planId}),
        )
        .timeout(const Duration(seconds: 12));
    final data = _decode(res) as Map<String, dynamic>;
    return '${data['checkout_url'] ?? ''}';
  }

  // ------------------------- Agent & Admin Endpoints -------------------------

  Future<void> replyToLead(String leadId, String replyText) async {
    final res = await http
        .patch(
          _uri('/api/inquiries/$leadId/reply'),
          headers: _headers(),
          body: jsonEncode({'reply_text': replyText}),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<Map<String, dynamic>> fetchAdminOverview() async {
    final res = await http
        .get(_uri('/api/admin/overview'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    return _decode(res) as Map<String, dynamic>;
  }

  Future<List<PropertyItem>> fetchAdminProperties() async {
    final res = await http
        .get(_uri('/api/admin/properties'), headers: _headers())
        .timeout(const Duration(seconds: 12));
    final list = (_decode(res) as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((m) => PropertyItem.fromJson(m, baseUrl: baseUrl))
        .toList();
  }

  Future<void> updateAdminPropertyApproval(
    int propertyId, {
    required bool isApproved,
    bool? isFeatured,
  }) async {
    final res = await http
        .patch(
          _uri('/api/admin/properties/$propertyId/approval'),
          headers: _headers(),
          body: jsonEncode({
            'is_approved': isApproved,
            if (isFeatured != null) 'is_featured': isFeatured,
          }),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<List<Map<String, dynamic>>> fetchAdminUsers() async {
    final res = await http
        .get(_uri('/api/admin/users'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    final list = (_decode(res) as List?) ?? const [];
    return list.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> verifyAdminUser(String userId, bool verified) async {
    final res = await http
        .patch(
          _uri('/api/admin/users/$userId'),
          headers: _headers(),
          body: jsonEncode({
            'agent_verified': verified,
            'proof_verified': verified,
          }),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<Map<String, dynamic>> fetchAlertPreferences() async {
    final res = await http
        .get(_uri('/api/alerts/preferences'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    return _decode(res) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateAlertPreferences({
    required String city,
    required String listingIntent,
    double? maxPrice,
    required int minBedrooms,
    required String frequency,
  }) async {
    final res = await http
        .put(
          _uri('/api/alerts/preferences'),
          headers: _headers(),
          body: jsonEncode({
            'city': city,
            'listing_intent': listingIntent,
            'max_price': maxPrice,
            'min_bedrooms': minBedrooms,
            'frequency': frequency,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return _decode(res) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sendTestPropertyAlert() async {
    final res = await http
        .post(_uri('/api/alerts/send-test'), headers: _headers())
        .timeout(const Duration(seconds: 15));
    return _decode(res) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> triggerAdminDailyDigests() async {
    final res = await http
        .post(_uri('/api/admin/alerts/send-digests'), headers: _headers())
        .timeout(const Duration(seconds: 25));
    return _decode(res) as Map<String, dynamic>;
  }
}
