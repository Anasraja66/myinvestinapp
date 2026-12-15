import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../features/auth/models/user_profile.dart';
import '../features/enquiries/models/inquiry_lead.dart';
import '../features/notifications/models/app_notification.dart';
import '../features/profile/models/subscription_plan.dart';
import '../features/properties/models/property_item.dart';

class AppState extends ChangeNotifier {
  static const _kTokenKey = 'mi_auth_token';
  static const _kBaseUrlKey = 'mi_api_base_url';
  static const _kSavedIdsKey = 'mi_saved_property_ids';

  final ApiClient api = ApiClient();

  UserProfile? currentUser;
  List<PropertyItem> allProperties = [];
  Set<int> savedIds = {};
  List<InquiryLead> leads = [];
  List<AppNotificationItem> notifications = [];
  List<SubscriptionPlan> plans = [];

  bool isLoadingProperties = false;
  String? propertyError;

  bool get isAuthenticated =>
      api.authToken != null && api.authToken!.isNotEmpty && currentUser != null;

  bool get isProductionApi => api.baseUrl == ApiConfig.productionUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kBaseUrlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      api.baseUrl = savedUrl;
    }
    api.authToken = prefs.getString(_kTokenKey);
    final localSaved = prefs.getStringList(_kSavedIdsKey) ?? const [];
    savedIds = localSaved.map((e) => int.tryParse(e)).whereType<int>().toSet();

    if (api.authToken != null && api.authToken!.isNotEmpty) {
      try {
        currentUser = await api.getMe();
      } catch (_) {
        api.authToken = null;
        await prefs.remove(_kTokenKey);
      }
    }
    await Future.wait([refreshProperties(), refreshNotifications()]);
    if (isAuthenticated) {
      await refreshUserCollections();
    }
  }

  Future<void> setApiBaseUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    api.baseUrl = trimmed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrlKey, trimmed);
    notifyListeners();
    await refreshProperties();
    await refreshNotifications();
  }

  Future<void> refreshProperties() async {
    isLoadingProperties = true;
    propertyError = null;
    notifyListeners();
    try {
      final res = await api.fetchProperties(limit: 30);
      allProperties = res.items;
    } catch (e) {
      propertyError = e.toString();
    } finally {
      isLoadingProperties = false;
      notifyListeners();
    }
  }

  Future<void> refreshUserCollections() async {
    if (!isAuthenticated) return;
    try {
      final saved = await api.fetchSavedProperties();
      savedIds = saved.map((e) => e.id).toSet();
      leads = await api.fetchMyLeads();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshNotifications() async {
    try {
      notifications = await api.fetchNotifications();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markAllNotificationsRead() async {
    notifications =
        notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
    if (isAuthenticated) {
      try {
        await api.markAllNotificationsRead();
      } catch (_) {}
    }
  }

  Future<void> markNotificationRead(int notifId) async {
    notifications = notifications
        .map((n) => n.id == notifId ? n.copyWith(isRead: true) : n)
        .toList();
    notifyListeners();
    if (isAuthenticated) {
      try {
        await api.markNotificationRead(notifId);
      } catch (_) {}
    }
  }

  Future<void> login(String email, String password) async {
    final res = await api.login(email: email, password: password);
    api.authToken = res.token;
    currentUser = res.user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, res.token);
    notifyListeners();
    await refreshUserCollections();
  }

  Future<void> register({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
  }) async {
    final res = await api.register(
      email: email,
      password: password,
      name: name,
      phone: phone,
      role: role,
    );
    api.authToken = res.token;
    currentUser = res.user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, res.token);
    notifyListeners();
    await refreshUserCollections();
  }

  Future<void> logout() async {
    api.authToken = null;
    currentUser = null;
    leads = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    notifyListeners();
  }

  Future<void> updateProfile(Map<String, dynamic> payload) async {
    if (currentUser == null) return;
    currentUser = await api.updateUser(currentUser!.id, payload);
    notifyListeners();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await api.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  Future<void> deleteAccount(String password) async {
    await api.deleteAccount(password);
    api.authToken = null;
    currentUser = null;
    leads = [];
    savedIds.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kSavedIdsKey);
    notifyListeners();
    await refreshProperties();
  }

  Future<void> toggleSaved(int propertyId) async {
    final removing = savedIds.contains(propertyId);
    if (removing) {
      savedIds.remove(propertyId);
    } else {
      savedIds.add(propertyId);
    }
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kSavedIdsKey, savedIds.map((e) => '$e').toList());

    if (isAuthenticated) {
      try {
        if (removing) {
          await api.unsaveProperty(propertyId);
        } else {
          await api.saveProperty(propertyId);
        }
      } catch (_) {}
    }
  }
}
