import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ChamberLocation { beraberi, ratanpur }

/// Tracks which chamber (Beraberi, Ratanpur, or neither) each doctor is currently in.
/// Both can be off (`null`), but a doctor cannot be in both at the same time.
class DoctorInChamberNotifier extends Notifier<Map<String, ChamberLocation?>> {
  @override
  Map<String, ChamberLocation?> build() => <String, ChamberLocation?>{};

  void setChamber(String doctorId, ChamberLocation location, bool enabled) {
    final next = Map<String, ChamberLocation?>.from(state);
    if (enabled) {
      next[doctorId] = location;
    } else if (next[doctorId] == location) {
      next.remove(doctorId);
    }
    state = next;
  }
}

final doctorInChamberProvider =
    NotifierProvider<DoctorInChamberNotifier, Map<String, ChamberLocation?>>(
  DoctorInChamberNotifier.new,
);
