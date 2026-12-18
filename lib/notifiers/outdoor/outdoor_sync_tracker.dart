import '../../models/outdoor_models.dart';

class OutdoorSyncTracker {
  static final Set<String> _deletedKeys = {};

  static String doctorKey(OutdoorDoctor d) =>
      '${d.nameEn.trim().toLowerCase()}|${d.name.trim().toLowerCase()}';

  static String labTestKey(OutdoorLabTest t) =>
      '${t.nameEn.trim().toLowerCase()}|${t.name.trim().toLowerCase()}';

  static String categoryKey(OutdoorCategory c) =>
      '${c.title.trim().toLowerCase()}|${(c.titleEn ?? '').trim().toLowerCase()}';

  static String _entry(DisplayScope scope, String type, String key) =>
      '${scope.name}:$type:$key';

  static void markDeleted(DisplayScope scope, String type, String key) {
    _deletedKeys.add(_entry(scope, type, key));
  }

  static void clearDeleted(DisplayScope scope, String type, String key) {
    _deletedKeys.remove(_entry(scope, type, key));
  }

  static bool isDeletedOnOther(
    DisplayScope currentScope,
    String type,
    String key,
  ) {
    return _deletedKeys.contains(_entry(currentScope.other, type, key));
  }
}

