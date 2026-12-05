import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/outdoor_models.dart';
import '../notifiers/outdoor_notifiers.dart';

final outdoorDoctorProvider = AsyncNotifierProvider.family<
    OutdoorDoctorNotifier, List<OutdoorDoctor>, DisplayScope>(
  (scope) => OutdoorDoctorNotifier(scope),
);

final outdoorLabTestProvider = AsyncNotifierProvider.family<
    OutdoorLabTestNotifier, List<OutdoorLabTest>, DisplayScope>(
  (scope) => OutdoorLabTestNotifier(scope),
);

final outdoorCategoryProvider = AsyncNotifierProvider.family<
    OutdoorCategoryNotifier, List<OutdoorCategory>, DisplayScope>(
  (scope) => OutdoorCategoryNotifier(scope),
);
