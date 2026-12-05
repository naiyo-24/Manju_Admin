import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/outdoor_models.dart';
import '../notifiers/outdoor_notifiers.dart';

final outdoorDoctorProvider = AsyncNotifierProvider.family<
    OutdoorDoctorNotifier, List<OutdoorDoctor>, bool>(
  (isWaiting) => OutdoorDoctorNotifier(isWaiting),
);

final outdoorLabTestProvider = AsyncNotifierProvider.family<
    OutdoorLabTestNotifier, List<OutdoorLabTest>, bool>(
  (isWaiting) => OutdoorLabTestNotifier(isWaiting),
);

final outdoorCategoryProvider = AsyncNotifierProvider.family<
    OutdoorCategoryNotifier, List<OutdoorCategory>, bool>(
  (isWaiting) => OutdoorCategoryNotifier(isWaiting),
);
