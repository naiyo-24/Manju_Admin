/// Parses an ISO-8601 timestamp from the backend into local [DateTime].
///
/// FastAPI/PostgreSQL often returns naive UTC strings without a trailing `Z`
/// (e.g. `2026-12-14T06:47:01.123456`). Without `Z`, Dart's `DateTime.parse`
/// treats them as local time, causing a 5h30m offset in IST.
DateTime parseServerTimestamp(String? raw) {
  if (raw == null || raw.trim().isEmpty) return DateTime.now();
  final trimmed = raw.trim();
  final hasTimezone = trimmed.endsWith('Z') ||
      trimmed.endsWith('z') ||
      RegExp(r'T.*[+-]\d{2}:?\d{2}$').hasMatch(trimmed);
  final parsed = DateTime.tryParse(hasTimezone ? trimmed : '${trimmed}Z');
  return (parsed ?? DateTime.now()).toLocal();
}
