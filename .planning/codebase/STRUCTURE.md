---
last_mapped_commit: ae6d2fdabaf1a67d0e042616cf22b773fa172615
last_mapped_at: 2026-12-01
---
</Architecture>
<Codebase Structure>
**Analysis Date:** 2026-12-01

## Directory Layout

```
Manju_Admin/
├── assets/                     # Static image assets (e.g., assets/manju.png)
├── lib/                        # Application Dart source code
│   ├── main.dart               # App entry point & ProviderScope root
│   ├── models/                 # Domain data models (Doctor, Appointment, LabBooking, LabTest)
│   ├── notifiers/              # Riverpod Notifier & AsyncNotifier state controllers
│   ├── providers/              # Riverpod provider definitions wrapping notifiers
│   ├── routes/                 # GoRouter configuration and auth redirect guard
│   ├── screens/                # Feature screens and feature-scoped modal dialogs
│   │   ├── appointments/       # Appointments list screen & add/details dialogs
│   │   ├── auth/               # Admin login screen
│   │   ├── dashboard/          # Responsive navigation shell & overview dashboard
│   │   ├── doctors/            # Doctors management screen & add/details dialogs
│   │   ├── lab_bookings/       # Lab bookings management screen & add/details dialogs
│   │   ├── lab_tests/          # Lab test catalog screen & add/edit dialog
│   │   └── medicines/          # Placeholder MedicineDeliveryScreen (currently unrouted)
│   ├── services/               # ApiClient singleton & domain REST/GraphQL services
│   ├── themes/                 # AppTheme colors, typography, and button styles
│   └── widgets/                # Shared reusable UI widgets (neumorphic cards, loaders, dropdown)
├── test/                       # Flutter widget/unit tests
├── android/                    # Android platform runner & Gradle config
├── ios/                        # iOS platform runner & Xcode project
├── macos/                      # macOS desktop runner & Xcode project
├── linux/                      # Linux desktop runner & CMake config
├── windows/                    # Windows desktop runner & CMake config
├── web/                        # Web runner (index.html, manifest.json, icons)
├── pubspec.yaml                # Dependencies, SDK constraints, and asset declarations
└── analysis_options.yaml       # Dart analyzer & flutter_lints configuration
```

## Directory Purposes

**`lib/models/`:**
- Purpose: Immutable Dart model classes representing backend entities.
- Contains: `fromJson` (supporting both camelCase GraphQL and snake_case REST keys), `toJson`, and `copyWith`.
- Key files: `lib/models/doctor.dart`, `lib/models/appointment.dart`, `lib/models/lab_booking.dart`, `lib/models/lab_test.dart`.

**`lib/notifiers/`:**
- Purpose: Business logic and state mutations for Riverpod providers.
- Contains: `AuthNotifier` (`Notifier<bool>`) and domain `AsyncNotifier<List<T>>` subclasses.
- Key files: `lib/notifiers/auth_notifier.dart`, `lib/notifiers/doctor_notifier.dart`, `lib/notifiers/appointment_notifier.dart`, `lib/notifiers/lab_booking_notifier.dart`, `lib/notifiers/lab_test_notifier.dart`.

**`lib/providers/`:**
- Purpose: Top-level Riverpod provider declarations consumed by UI and router.
- Contains: Thin `NotifierProvider` / `AsyncNotifierProvider` definitions.
- Key files: `lib/providers/auth_provider.dart`, `lib/providers/doctor_provider.dart`, `lib/providers/appointment_provider.dart`, `lib/providers/lab_booking_provider.dart`, `lib/providers/lab_test_provider.dart`.

**`lib/routes/`:**
- Purpose: Application routing and authentication guard.
- Contains: `routerProvider` (`Provider<GoRouter>`) with `StatefulShellRoute.indexedStack`.
- Key files: `lib/routes/app_router.dart`.

**`lib/screens/`:**
- Purpose: Feature-organized UI pages and their private/scoped dialogs.
- Contains: One subdirectory per feature; dialogs live in `<feature>/widgets/`.
- Key files: `lib/screens/dashboard/dashboard_shell.dart`, `lib/screens/dashboard/dashboard_screen.dart`, `lib/screens/auth/login_screen.dart`, `lib/screens/doctors/doctor_bookings_screen.dart`, `lib/screens/appointments/appointments_screen.dart`, `lib/screens/lab_bookings/lab_bookings_screen.dart`, `lib/screens/lab_tests/lab_tests_screen.dart`.

**`lib/services/`:**
- Purpose: Network transport layer for GraphQL queries and Dio REST requests.
- Contains: `ApiClient` singleton and per-domain service classes.
- Key files: `lib/services/api_client.dart`, `lib/services/doctor_service.dart`, `lib/services/appointment_service.dart`, `lib/services/lab_booking_service.dart`, `lib/services/lab_test_service.dart`.

**`lib/themes/`:**
- Purpose: Centralized design tokens and `ThemeData`.
- Contains: Brand colors, neumorphic shadow colors, text styles, and button styles.
- Key files: `lib/themes/app_theme.dart`.

**`lib/widgets/`:**
- Purpose: Cross-feature reusable UI components.
- Contains: `AdminStatCard`, `CustomDropdown`, `NeumorphicCard`, `NeumorphicLoader`.
- Key files: `lib/widgets/neumorphic_card.dart`, `lib/widgets/admin_stat_card.dart`, `lib/widgets/neumorphic_loader.dart`, `lib/widgets/custom_dropdown.dart`.

**`test/`:**
- Purpose: Automated test suite.
- Contains: Default Flutter widget test scaffold (`test/widget_test.dart`).

## Key File Locations

**Entry Points:**
- `lib/main.dart`: Initializes `ApiClient()` and launches `ManjuAdminApp` inside `ProviderScope`.
- `lib/routes/app_router.dart`: Defines `/login`, `/dashboard`, `/doctors`, `/appointments`, `/lab-bookings`, `/lab_tests`.

**Configuration:**
- `pubspec.yaml`: Package dependencies (`flutter_riverpod`, `go_router`, `dio`, `graphql_flutter`, `shared_preferences`, etc.) and `assets/` registration.
- `analysis_options.yaml`: Linter rules (`package:flutter_lints/flutter.yaml`).

**Core Logic:**
- `lib/services/api_client.dart`: Network client singleton, base URLs, `AuthLink`, and error handling.
- `lib/notifiers/auth_notifier.dart`: Admin login, logout, and token persistence.
- `lib/screens/dashboard/dashboard_shell.dart`: Responsive sidebar/bottom navigation shell.

**Testing:**
- `test/widget_test.dart`: Test entrypoint.

## Naming Conventions

**Files:**
- `snake_case.dart` for all Dart files, suffixed by architectural role: `*_screen.dart`, `*_dialog.dart`, `*_provider.dart`, `*_notifier.dart`, `*_service.dart`.

**Directories:**
- `snake_case` pluralized by layer (`models`, `notifiers`, `providers`, `routes`, `screens`, `services`, `themes`, `widgets`) and feature (`appointments`, `doctors`, `lab_bookings`, `lab_tests`, `medicines`).

## Where to Add New Code

**New Feature (e.g., Medicine Delivery):**
- Model: `lib/models/<entity>.dart`
- Service: `lib/services/<entity>_service.dart`
- Notifier & Provider: `lib/notifiers/<entity>_notifier.dart` and `lib/providers/<entity>_provider.dart`
- Screen & Dialogs: `lib/screens/<feature>/<feature>_screen.dart` and `lib/screens/<feature>/widgets/*.dart`
- Route & Nav Item: Register a new `StatefulShellBranch` in `lib/routes/app_router.dart` and matching `NavigationRailDestination` / `NavigationDestination` in `lib/screens/dashboard/dashboard_shell.dart`
- Tests: `test/<feature>_test.dart`

**New Shared Widget:**
- Implementation: `lib/widgets/<widget_name>.dart`

**Utilities / Theme Tokens:**
- Design tokens: `lib/themes/app_theme.dart`
- Network/error helpers: `lib/services/api_client.dart`

## Special Directories

**`.dart_tool/` & `build/`:**
- Purpose: Flutter/Dart build caches, package config, and compiled artifacts.
- Generated: Yes
- Committed: No

**`.planning/`:**
- Purpose: GSD planning and codebase analysis documents.
- Generated: Yes
- Committed: Yes (orchestrator-managed)

---

*Structure analysis: 2026-12-01*
