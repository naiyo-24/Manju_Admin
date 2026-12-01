---
last_mapped_commit: ae6d2fdabaf1a67d0e042616cf22b773fa172615
last_mapped_at: 2026-12-01
---
# Testing Patterns

**Analysis Date:** 2026-12-01

## Test Framework

**Runner:**
- `flutter_test` (Flutter SDK) configured under `dev_dependencies` in `pubspec.yaml`.
- No custom test configuration file (e.g., `dart_test.yaml`) exists.
- Native test targets exist as default Flutter templates in `ios/RunnerTests/RunnerTests.swift` and `macos/RunnerTests/RunnerTests.swift`.

**Assertion Library:**
- `flutter_test` (`expect`, `find`, `findsNothing`, `findsOneWidget`, etc.).

**Run Commands:**
```bash
flutter test                   # Run all Dart/Flutter tests
flutter test test/widget_test.dart  # Run a specific test file
flutter test --coverage        # Run tests and generate lcov.info coverage
flutter analyze                # Run static analysis against analysis_options.yaml
```

## Test File Organization

**Location:**
- Place all Dart/Flutter tests in the top-level `test/` directory, mirroring `lib/` structure as tests grow (e.g., `test/models/`, `test/services/`, `test/notifiers/`, `test/widgets/`).

**Naming:**
- Suffix all test files with `_test.dart` (e.g., `test/widget_test.dart`).

**Structure:**
```
test/
└── widget_test.dart
```

## Test Structure

**Suite Organization:**
```dart
// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:manju_admin/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: ManjuAdminApp()));
    expect(find.text('Manju Medical Admin'), findsNothing);
  });
}
```

**Patterns:**
- Wrap widget trees under test in `ProviderScope(...)` because the app uses `flutter_riverpod` (`ManjuAdminApp` extends `ConsumerWidget`).
- Use `testWidgets` for widget/UI tests and `test` / `group` for unit tests.
- Note: `ManjuAdminApp` reads `routerProvider`, which watches `authProvider` (`AuthNotifier` reads `SharedPreferences`), and `main()` initializes `ApiClient()`. Widget tests that render `ManjuAdminApp` or screens directly should override providers or initialize `SharedPreferences.setMockInitialValues({})` as needed.

## Mocking

**Framework:** None currently installed in `pubspec.yaml` (`mockito`, `mocktail`, and `http_mock_adapter` are not present).

**Patterns:**
- Use Riverpod `ProviderScope(overrides: [...])` to stub or override `authProvider`, `doctorProvider`, `appointmentProvider`, `labBookingProvider`, and `labTestProvider` in widget tests.
- Use `SharedPreferences.setMockInitialValues({...})` from `shared_preferences` when testing `AuthNotifier` (`lib/notifiers/auth_notifier.dart`) or `LoginScreen` (`lib/screens/auth/login_screen.dart`).
- If adding service-level unit tests, add `mocktail` (or `http_mock_adapter` for `Dio`) to `dev_dependencies` in `pubspec.yaml`, or inject `Dio` and `GraphQLClient` into services (`DoctorService`, `AppointmentService`, etc.) instead of reading `ApiClient()` singletons directly.

**What to Mock:**
- `Dio` and `GraphQLClient` network calls in service tests.
- `SharedPreferences` in auth/login tests.
- `FilePicker` / `ImagePicker` platform channels in dialog/export tests.

**What NOT to Mock:**
- Pure data models (`Doctor`, `Appointment`, `LabBooking`, `LabTest`)—test `fromJson`, `toJson`, and `copyWith` with real map payloads.
- Pure UI widgets (`NeumorphicCard`, `AdminStatCard`, `NeumorphicLoader`).

## Fixtures and Factories

**Test Data:**
- No shared fixture or factory files exist yet. Construct model instances or JSON `Map<String, dynamic>` literals inline within test files, or place shared test builders under `test/fixtures/` when adding unit/widget suites.

**Location:**
- Not established (recommended: `test/fixtures/`).

## Coverage

**Requirements:** None enforced.

**View Coverage:**
```bash
flutter test --coverage
# Generates coverage/lcov.info
```

## Test Types

**Unit Tests:**
- Not yet implemented. Target `lib/models/*.dart` (`fromJson`/`toJson` dual camelCase/snake_case parsing), `lib/services/api_client.dart` (`handleError`), and `lib/notifiers/*.dart`.

**Widget Tests:**
- Minimal smoke test only (`test/widget_test.dart` verifies `ManjuAdminApp` pumps inside `ProviderScope`).

**Integration Tests:**
- Not used (`integration_test` is not configured in `pubspec.yaml`).

## Common Patterns

**Async Testing:**
- Use `async` / `await` with `await tester.pumpWidget(...)` and `await tester.pumpAndSettle()` for widget tests involving `AsyncNotifier` or animations (`Shimmer` in `NeumorphicLoader` may require `tester.pump()` instead of `pumpAndSettle()` due to continuous animation).

**Error Testing:**
- Not yet implemented in `test/`. For future service/notifier tests, assert `throwsException` when `Dio` throws `DioException` or `GraphQLClient` returns `QueryResult` with `hasException == true`.

---

*Testing analysis: 2026-12-01*
