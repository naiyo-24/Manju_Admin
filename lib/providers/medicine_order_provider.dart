import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/medicine_order.dart';
import '../notifiers/medicine_order_notifier.dart';
import 'auth_provider.dart';

final medicineOrderProvider =
    AsyncNotifierProvider<MedicineOrderNotifier, List<MedicineOrder>>(() {
  return MedicineOrderNotifier();
});

/// Reads the currently authenticated admin's `user_id` from SharedPreferences
/// (re-evaluated whenever [authProvider] changes).
final currentAdminUserIdProvider = FutureProvider<String?>((ref) async {
  ref.watch(authProvider);
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('user_id');
});
