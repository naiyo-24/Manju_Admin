import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/ad_banner_provider.dart';
import '../providers/appointment_provider.dart';
import '../providers/doctor_department_provider.dart';
import '../providers/doctor_provider.dart';
import '../providers/lab_booking_provider.dart';
import '../providers/lab_test_provider.dart';
import '../providers/medicine_order_provider.dart';
import '../providers/outdoor_providers.dart';
import '../providers/testimonial_provider.dart';
import '../services/api_client.dart';

class AuthNotifier extends Notifier<bool> {
  static bool initialAuthState = false;

  static const _sessionKeys = [
    'access_token',
    'user_id',
    'role',
    'tenant_id',
  ];

  @override
  bool build() {
    ApiClient().setOnUnauthorized(logout);
    if (!initialAuthState) {
      _checkLoginStatus();
    }
    return initialAuthState;
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    if (token != null && token.isNotEmpty) {
      ApiClient().setToken(token);
      state = true;
    } else {
      ApiClient().clearToken();
      state = false;
    }
  }

  void _invalidateAllDataProviders() {
    ref.invalidate(doctorProvider);
    ref.invalidate(doctorDepartmentProvider);
    ref.invalidate(appointmentProvider);
    ref.invalidate(labBookingProvider);
    ref.invalidate(labTestProvider);
    ref.invalidate(medicineOrderProvider);
    ref.invalidate(testimonialProvider);
    ref.invalidate(adBannerProvider);
    ref.invalidate(outdoorDoctorProvider);
    ref.invalidate(outdoorLabTestProvider);
    ref.invalidate(outdoorCategoryProvider);
  }

  Future<void> _clearSessionStorage() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _sessionKeys) {
      await prefs.remove(key);
    }
  }

  Future<void> login(String email, String password) async {
    try {
      // Ensure no stale token or cached data leaks into the new login
      ApiClient().clearToken();
      await _clearSessionStorage();
      _invalidateAllDataProviders();

      final response = await ApiClient().dio.post(
        '/api/auth/admin-login',
        data: {'email': email, 'password': password},
      );

      final data = response.data as Map<String, dynamic>;
      final token = data['access_token']?.toString();
      if (token == null || token.isEmpty) {
        throw Exception('No access token found');
      }

      // Persist full session identity
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', token);

      final userId = data['user_id']?.toString();
      if (userId != null && userId.isNotEmpty) {
        await prefs.setString('user_id', userId);
      }

      final role = data['role']?.toString();
      if (role != null && role.isNotEmpty) {
        await prefs.setString('role', role);
      }

      final tenantId = data['tenant_id']?.toString();
      if (tenantId != null && tenantId.isNotEmpty) {
        await prefs.setString('tenant_id', tenantId);
      } else {
        await prefs.remove('tenant_id');
      }

      // Inject new token & reset GraphQL store before triggering fresh fetches
      ApiClient().setToken(token);
      _invalidateAllDataProviders();

      state = true;
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> logout() async {
    await _clearSessionStorage();

    // Clear network token & GraphQL cache
    ApiClient().clearToken();

    // Reset all in-memory Riverpod providers so next user starts clean
    _invalidateAllDataProviders();

    state = false;
  }
}
