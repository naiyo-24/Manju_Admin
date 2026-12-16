import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/doctor_department.dart';
import '../notifiers/doctor_department_notifier.dart';

final doctorDepartmentProvider =
    AsyncNotifierProvider<DoctorDepartmentNotifier, List<DoctorDepartment>>(
  DoctorDepartmentNotifier.new,
);
