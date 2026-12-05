import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/outdoor_models.dart';
import '../notifiers/outdoor_notifiers.dart';

final outdoorDoctorProvider =
    AsyncNotifierProvider<OutdoorDoctorNotifier, List<OutdoorDoctor>>(() {
  return OutdoorDoctorNotifier();
});

final outdoorLabTestProvider =
    AsyncNotifierProvider<OutdoorLabTestNotifier, List<OutdoorLabTest>>(() {
  return OutdoorLabTestNotifier();
});

final outdoorCategoryProvider =
    AsyncNotifierProvider<OutdoorCategoryNotifier, List<OutdoorCategory>>(() {
  return OutdoorCategoryNotifier();
});
