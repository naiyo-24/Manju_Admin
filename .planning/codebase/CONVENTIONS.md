---
last_mapped_commit: ae6d2fdabaf1a67d0e042616cf22b773fa172615
last_mapped_at: 2026-12-01
---
# Coding Conventions

**Analysis Date:** 2026-12-01

## Naming Patterns

**Files:**
- Use `snake_case.dart` for all Dart files across `lib/` and `test/`.
- Match the primary class or feature name with a role suffix:
  - Models: `lib/models/doctor.dart`, `lib/models/lab_booking.dart`
  - Services: `lib/services/doctor_service.dart`, `lib/services/api_client.dart`
  - Notifiers: `lib/notifiers/doctor_notifier.dart`, `lib/notifiers/auth_notifier.dart`
  - Providers: `lib/providers/doctor_provider.dart`, `lib/providers/auth_provider.dart`
  - Screens: `lib/screens/doctors/doctor_bookings_screen.dart`, `lib/screens/auth/login_screen.dart`
  - Dialog widgets (feature-scoped): `lib/screens/doctors/widgets/add_doctor_dialog.dart`
  - Shared widgets: `lib/widgets/neumorphic_card.dart`, `lib/widgets/neumorphic_loader.dart`

**Classes & Types:**
- Use `PascalCase` for all classes, widgets, notifiers, and services: `Doctor`, `DoctorService`, `DoctorNotifier`, `NeumorphicCard`, `AddDoctorDialog`.
- Name private widget state classes with a leading underscore and `State` suffix: `_LoginScreenState` in `lib/screens/auth/login_screen.dart`, `_AddDoctorDialogState` in `lib/screens/doctors/widgets/add_doctor_dialog.dart`.

**Functions & Methods:**
- Use `camelCase` for all public methods and top-level functions: `getDoctors()`, `createDoctor()`, `uploadDoctorImage()`, `handleError()`.
- Prefix private helper methods with an underscore: `_fetchDoctors()`, `_checkLoginStatus()`, `_handleLogin()`, `_buildTextField()`, `_buildShimmerCard()`.

**Variables & Constants:**
- Use `camelCase` for local variables, fields, and Riverpod providers: `doctorProvider`, `authProvider`, `routerProvider`, `_graphQLClient`, `_isLoading`.
- Prefix private instance fields and private static constants with an underscore: `_dio`, `_authToken`, `_getDoctorsQuery`.
- Place shared theme and API constants as `static const` or `static final` members on dedicated classes (`AppTheme.primaryGreen`, `AppTheme.defaultScreenPadding` in `lib/themes/app_theme.dart`; `ApiClient.baseUrl`, `ApiClient.graphqlEndpoint` in `lib/services/api_client.dart`).

## Code Style

**Formatting:**
- Follow standard Dart formatting (`dart format`, 2-space indentation). No custom formatter config file exists.
- Prefer single quotes (`'...'`) for strings, though double quotes appear occasionally (e.g., `"No access token found"` in `lib/notifiers/auth_notifier.dart`).
- Keep `prefer_single_quotes` and `avoid_print` commented out in `analysis_options.yaml`; enforce them by convention rather than lint errors.

**Linting:**
- `analysis_options.yaml` includes `package:flutter_lints/flutter.yaml` with no custom rule overrides:
```yaml
include: package:flutter_lints/flutter.yaml
```
- Run `flutter analyze` before committing to catch analyzer warnings and `flutter_lints` violations.
- Avoid `// ignore:` or `// ignore_for_file:` suppressions (none are used in `lib/`).

## Import Organization

**Order:**
1. Dart SDK imports (`import 'dart:typed_data';`, `import 'dart:convert';`)
2. Package imports (`import 'package:flutter/material.dart';`, `import 'package:flutter_riverpod/flutter_riverpod.dart';`, `import 'package:dio/dio.dart';`)
3. Relative project imports (`import '../models/doctor.dart';`, `import '../../themes/app_theme.dart';`)

**Path Aliases:**
- Use relative imports within `lib/` (`../models/...`, `../../widgets/...`, `../../../themes/...`).
- Use `package:manju_admin/...` imports only in `test/` (`import 'package:manju_admin/main.dart';` in `test/widget_test.dart`).

## Data Models

**Pattern:**
- Define immutable model classes with `final` fields in `lib/models/`.
- Provide a named-parameter constructor with `required` for mandatory fields and sensible defaults for optional fields.
- Implement `copyWith(...)`, `factory Model.fromJson(Map<String, dynamic> json)`, and `Map<String, dynamic> toJson()`.
- Handle both `camelCase` (GraphQL responses) and `snake_case` (REST responses) in `fromJson`, and serialize to `snake_case` in `toJson`:
```dart
// lib/models/doctor.dart
factory Doctor.fromJson(Map<String, dynamic> json) {
  return Doctor(
    id: json['id'] as String,
    name: json['name'] as String,
    specialtyKey: json['specialty_key'] as String? ?? json['specialtyKey'] as String? ?? '',
    experience: json['experience'] as String? ?? '',
    fee: (json['fee'] as num?)?.toDouble() ?? 0.0,
    about: json['about'] as String? ?? '',
    imageUrl: json['image_url'] as String? ?? json['imageUrl'] as String?,
  );
}

Map<String, dynamic> toJson() {
  return {
    if (id.isNotEmpty) 'id': id,
    'name': name,
    'specialty_key': specialtyKey, // Backend expects snake_case
    'experience': experience,
    'fee': fee,
    'about': about,
  };
}
```

## Error Handling

**Network & Service Layer:**
- Centralize error message extraction in `ApiClient().handleError(dynamic error)` (`lib/services/api_client.dart`), which normalizes `DioException`, GraphQL `OperationException`, and generic errors into a `String`.
- In GraphQL service methods, check `result.hasException` and throw `Exception(ApiClient().handleError(result.exception))`.
- In REST (`Dio`) service methods, wrap calls in `try/catch` and rethrow `Exception(ApiClient().handleError(e))`:
```dart
// lib/services/doctor_service.dart
Future<Doctor> createDoctor(Doctor doctor) async {
  try {
    final response = await _dio.post(
      '/api/admin/doctors/',
      data: doctor.toJson(),
    );
    return Doctor.fromJson(response.data as Map<String, dynamic>);
  } catch (e) {
    throw Exception(ApiClient().handleError(e));
  }
}
```

**Notifier Layer:**
- In `AsyncNotifier.load*()` methods, transition `state = const AsyncValue.loading()` and catch into `state = AsyncValue.error(e, stack)`.
- In mutation methods (`add*`, `update*`, `delete*`), log failures with `debugPrint('Error ...: $e')` and `rethrow` so UI callers can display feedback (as in `lib/notifiers/lab_test_notifier.dart`). Note that `lib/notifiers/doctor_notifier.dart` currently catches without `rethrow`; prefer `rethrow` for consistent UI error reporting.

**UI Layer:**
- Guard `BuildContext` usage after `await` with `if (mounted)` (in `State`/`ConsumerState`) or `if (context.mounted)` (in `ConsumerWidget` callbacks).
- Display user-facing errors via `ScaffoldMessenger.of(context).showSnackBar(...)`, stripping the `'Exception: '` prefix when formatting caught exceptions (`e.toString().replaceAll('Exception: ', '')` in `lib/screens/auth/login_screen.dart`).

## Logging

**Framework:** `debugPrint` from `package:flutter/foundation.dart` for application logs; `PrettyDioLogger` (`pretty_dio_logger`) for HTTP request/response logging in `lib/services/api_client.dart`.

**Patterns:**
- Never use `print()` in production code; use `debugPrint('Error <action>: $e')` inside notifier `catch` blocks.
- Configure `PrettyDioLogger` once on the `Dio` instance in `ApiClient.initialize()`.

## Comments

**When to Comment:**
- Use concise inline `//` comments to explain non-obvious backend expectations, workarounds, or section dividers (e.g., `// Backend expects snake_case` in `lib/models/doctor.dart`, `// A default filename is required by most backends` in `lib/services/doctor_service.dart`, `// 1. Initialize Dio` in `lib/services/api_client.dart`).

**JSDoc/TSDoc (Dartdoc):**
- `///` doc comments are not currently used in `lib/`. Add `///` doc comments when introducing shared utilities or public widget APIs that need usage documentation.

## Function & Widget Design

**Widgets:**
- Use `ConsumerWidget` for stateless screens reading Riverpod providers (`DoctorBookingsScreen` in `lib/screens/doctors/doctor_bookings_screen.dart`).
- Use `ConsumerStatefulWidget` for screens/dialogs managing `TextEditingController`s or local UI flags (`LoginScreen`, `AddDoctorDialog`), and always dispose controllers in `dispose()`.
- Extract repeated form input or card builders into private `_build*` helper methods on the widget/state class (e.g., `_buildTextField`, `_buildShimmerCard`).
- Use `const` constructors (`const NeumorphicCard({super.key, ...})`) wherever possible.

**State Management (Riverpod):**
- Separate notifier classes (`lib/notifiers/*_notifier.dart`) from provider declarations (`lib/providers/*_provider.dart`).
- Keep provider files minimal—one `AsyncNotifierProvider` or `NotifierProvider` per file:
```dart
// lib/providers/doctor_provider.dart
final doctorProvider = AsyncNotifierProvider<DoctorNotifier, List<Doctor>>(() {
  return DoctorNotifier();
});
```

## Module Design

**Exports:**
- Use direct file imports; do not use barrel files (`index.dart` / `models.dart`).

**Singletons:**
- `ApiClient` (`lib/services/api_client.dart`) uses a private constructor (`ApiClient._internal()`) and factory constructor (`factory ApiClient() => _instance;`). Call `ApiClient().initialize()` once in `main()` (`lib/main.dart`) before `runApp()`.

---

*Convention analysis: 2026-12-01*
