import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the set of doctor IDs currently marked as "In Chamber".
/// Ready to be wired to backend REST/WebSocket APIs when configured.
class DoctorInChamberNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void toggle(String doctorId) {
    final next = Set<String>.from(state);
    if (next.contains(doctorId)) {
      next.remove(doctorId);
    } else {
      next.add(doctorId);
    }
    state = next;
  }

  void setInChamber(String doctorId, bool inChamber) {
    final next = Set<String>.from(state);
    if (inChamber) {
      next.add(doctorId);
    } else {
      next.remove(doctorId);
    }
    state = next;
  }
}

final doctorInChamberProvider =
    NotifierProvider<DoctorInChamberNotifier, Set<String>>(
  DoctorInChamberNotifier.new,
);
