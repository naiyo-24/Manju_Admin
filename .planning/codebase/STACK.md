---
last_mapped_commit: ae6d2fdabaf1a67d0e042616cf22b773fa172615
last_mapped_at: 2026-12-01
---
# Technology Stack

**Analysis Date:** 2026-12-01

## Languages

**Primary:**
- Dart (`sdk: ^3.12.2` in `pubspec.yaml`) - Application logic, UI, state management, models, and network services across `lib/` and `test/`

**Secondary:**
- Kotlin (JVM 17 target in `android/app/build.gradle.kts`) - Android Gradle build configuration (`android/app/build.gradle.kts`)
- Swift (`ios/Runner/AppDelegate.swift`, `ios/Runner/SceneDelegate.swift`) - iOS application lifecycle runner
- HTML/JavaScript (`web/index.html`) - Flutter Web bootstrap shell

## Runtime

**Environment:**
- Flutter SDK (channel `stable`, revision `058e0af2c2b57e369d905a03ac9748b0ebf543c6` in `.metadata`)
- Multi-platform targets configured: Android, iOS, Web, macOS, Linux, Windows (`android/`, `ios/`, `web/`, `macos/`, `linux/`, `windows/`)

**Package Manager:**
- Pub (`flutter pub` / `dart pub`)
- Lockfile: `pubspec.lock` (present)

## Frameworks

**Core:**
- Flutter (`flutter` SDK) - Cross-platform UI framework with Material Design (`uses-material-design: true` in `pubspec.yaml`, `MaterialApp.router` in `lib/main.dart`)
- `flutter_riverpod` `^3.4.2` (resolved `3.4.2`) - State management using `Notifier`, `Provider`, `NotifierProvider`, and `ConsumerWidget` (`lib/providers/`, `lib/notifiers/`)
- `go_router` `^17.5.0` (resolved `17.5.0`) - Declarative routing with `StatefulShellRoute.indexedStack` and auth redirect guards (`lib/routes/app_router.dart`)

**Testing:**
- `flutter_test` (SDK) - Widget and unit testing framework (`test/widget_test.dart`)

**Build/Dev:**
- `flutter_lints` `^6.0.0` (resolved `6.0.0`) - Static analysis ruleset included via `analysis_options.yaml` (`package:flutter_lints/flutter.yaml`)
- Gradle Kotlin DSL (`android/app/build.gradle.kts`) - Android build system with Java/Kotlin 17 target

## Key Dependencies

**Critical:**
- `dio` `^5.11.0` (resolved `5.11.0`) - Primary HTTP client for REST API requests, multipart file uploads, and raw GraphQL POST queries (`lib/services/api_client.dart`, `lib/services/lab_booking_service.dart`)
- `graphql_flutter` `^5.3.0` (resolved `5.3.0`) - GraphQL client (`GraphQLClient`, `HttpLink`, `AuthLink`, `GraphQLCache`) used for fetching doctors, appointments, and lab catalog (`lib/services/api_client.dart`, `lib/services/doctor_service.dart`, `lib/services/appointment_service.dart`, `lib/services/lab_test_service.dart`)
- `shared_preferences` `^2.5.5` (resolved `2.5.5`) - Local key-value persistence for JWT `access_token` (`lib/notifiers/auth_notifier.dart`, `lib/screens/auth/login_screen.dart`)

**Infrastructure & UI:**
- `pretty_dio_logger` `^1.4.0` (resolved `1.4.0`) - Dio interceptor logging request headers/bodies, response bodies, and errors (`lib/services/api_client.dart`)
- `file_picker` `^12.0.0` (resolved `12.0.0`) - Native/web file selection and save dialogs for PDFs, CSV import/export (`lib/screens/appointments/widgets/add_appointment_dialog.dart`, `lib/screens/lab_bookings/widgets/lab_booking_details_dialog.dart`, `lib/screens/lab_tests/lab_tests_screen.dart`, `lib/screens/doctors/doctor_bookings_screen.dart`)
- `image_picker` `^1.2.3` (resolved `1.2.3`) - Image selection for doctor profile photos (`lib/screens/doctors/widgets/add_doctor_dialog.dart`)
- `csv` `^8.0.0` (resolved `8.0.0`) - CSV encoding and decoding for bulk lab test import and doctor/lab catalog export (`lib/screens/lab_tests/lab_tests_screen.dart`, `lib/screens/doctors/doctor_bookings_screen.dart`)
- `intl` `^0.20.3` (resolved `0.20.3`) - Date formatting across appointment and lab booking screens (`lib/screens/appointments/`, `lib/screens/lab_bookings/`)
- `shimmer` `^3.0.0` (resolved `3.0.0`) - Skeleton loading animations (`lib/widgets/neumorphic_loader.dart`)
- `cupertino_icons` `^1.0.8` (resolved `1.0.9`) - iOS-style icon set
- `http` `^1.6.0` (resolved `1.6.0`) - Declared in `pubspec.yaml` (no direct imports in `lib/`)
- `uuid` `^4.6.0` (resolved `4.6.0`) - Declared in `pubspec.yaml` (no direct imports in `lib/`)

## Configuration

**Environment:**
- No `.env` files or environment variable loaders detected; environment switching uses Flutter's compile-time `kReleaseMode` constant in `lib/services/api_client.dart`
- Debug/Profile URL: `http://localhost:8000`
- Release URL: `https://newappbackend.manjumedicalstores.com`
- GraphQL endpoint: `$baseUrl/graphql`

**Build:**
- `pubspec.yaml` - Package metadata (`manju_admin`, version `1.0.0+1`), dependencies, and `assets/` bundle
- `analysis_options.yaml` - Dart analyzer lint configuration
- `android/app/build.gradle.kts` - Android `applicationId = "com.manjumedical.manju_admin"`, Java 17 / JVM 17
- `ios/Runner/Info.plist` - iOS bundle display name (`Manju Admin`) and orientation settings
- `web/index.html` and `web/manifest.json` - Flutter Web entry point and PWA manifest

## Platform Requirements

**Development:**
- Flutter SDK compatible with Dart `^3.12.2`
- Local Manju Medicine FastAPI backend running on `http://localhost:8000` for debug builds (`lib/services/api_client.dart`)

**Production:**
- Multi-platform Flutter client (Web, Android, iOS, macOS, Linux, Windows)
- Note: `android/app/build.gradle.kts` currently configures release builds with debug signing (`signingConfigs.getByName("debug")`)
- Connects over HTTPS to `https://newappbackend.manjumedicalstores.com` when compiled with `kReleaseMode` (`lib/services/api_client.dart`)

---

*Stack analysis: 2026-12-01*
