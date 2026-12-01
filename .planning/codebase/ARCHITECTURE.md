---
last_mapped_commit: ae6d2fdabaf1a67d0e042616cf22b773fa172615
last_mapped_at: 2026-12-01
---
<!-- refreshed: 2026-12-01 -->
</External Integrations>
<Architecture>
**Analysis Date:** 2026-12-01

## System Overview

```text
┌──────────────────────────────────────────────────────────────────────┐
│                        Presentation Layer                            │
│   `lib/screens/**`  (ConsumerWidget / ConsumerStatefulWidget)        │
│   `lib/widgets/**`  (Reusable Neumorphic & Form UI Components)       │
├──────────────────┬──────────────────┬────────────────────────────────┤
│  `lib/routes/    │  `lib/themes/    │  Feature Screens & Dialogs     │
│   app_router.dart`│  app_theme.dart`│  (`dashboard`, `doctors`,      │
│  (GoRouter)      │  (AppTheme)      │   `appointments`, `lab_*`)     │
└────────┬─────────┴──────────────────┴───────────────┬────────────────┘
         │                                            │
         ▼                                            ▼
┌──────────────────────────────────────────────────────────────────────┐
│                    State Management Layer (Riverpod)                 │
│  `lib/providers/*.dart` (Provider / NotifierProvider / AsyncNotifier)│
│  `lib/notifiers/*.dart` (AuthNotifier, DoctorNotifier, etc.)         │
└─────────────────────────────────┬────────────────────────────────────┘
                                  │
                                  ▼
┌──────────────────────────────────────────────────────────────────────┐
│                         Service & Model Layer                        │
│  `lib/services/*.dart` (Domain services: Doctor, Appointment, Lab*)  │
│  `lib/models/*.dart`   (Immutable data models with JSON mapping)     │
└─────────────────────────────────┬────────────────────────────────────┘
                                  │
                                  ▼
┌──────────────────────────────────────────────────────────────────────┐
│                         Network & Storage                            │
│  `lib/services/api_client.dart` (Singleton: Dio REST + GraphQLClient)│
│  `SharedPreferences` (Local token & credential persistence)          │
└──────────────────────────────────────────────────────────────────────┘
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| App Bootstrap | Initializes `ApiClient()` singleton and wraps root in Riverpod `ProviderScope` | `lib/main.dart` |
| Router & Auth Guard | Declarative `GoRouter` with `StatefulShellRoute.indexedStack` and auth redirect | `lib/routes/app_router.dart` |
| Responsive Shell | Adaptive `NavigationRail` (desktop >= 800px) / `NavigationBar` (mobile) + exit dialog | `lib/screens/dashboard/dashboard_shell.dart` |
| State Providers | Exposes Riverpod `NotifierProvider` and `AsyncNotifierProvider` instances | `lib/providers/*.dart` |
| State Notifiers | Owns async CRUD state (`AsyncValue<List<T>>`) and auth state (`bool`) | `lib/notifiers/*.dart` |
| Domain Services | Executes GraphQL queries for reads and Dio REST calls for mutations/uploads | `lib/services/*_service.dart` |
| Network Client | Singleton managing `Dio` (`baseUrl`, `PrettyDioLogger`) and `GraphQLClient` (`AuthLink`) | `lib/services/api_client.dart` |
| Data Models | Immutable domain classes with `copyWith`, `fromJson`, and `toJson` | `lib/models/*.dart` |
| Theme & Design System | Neumorphic beige/green palette, typography, and button styles | `lib/themes/app_theme.dart` |

## Pattern Overview

**Overall:** Layered Flutter MVVM-adjacent architecture using Riverpod `AsyncNotifier` + Service + Model separation with a hybrid GraphQL/REST backend client.

**Key Characteristics:**
- **Reactive State with Riverpod:** UI screens extend `ConsumerWidget` or `ConsumerStatefulWidget` and watch `AsyncNotifierProvider`s (`doctorProvider`, `appointmentProvider`, `labBookingProvider`, `labTestProvider`) and `NotifierProvider` (`authProvider`).
- **Hybrid Network Protocol:** Read/list operations use GraphQL queries (`/graphql`), while mutations (create, update, patch, delete, multipart file uploads) use REST endpoints (`/api/...`) via `Dio`.
- **Stateful Shell Navigation:** `GoRouter` uses `StatefulShellRoute.indexedStack` in `lib/routes/app_router.dart` so tab branches (`/dashboard`, `/doctors`, `/appointments`, `/lab-bookings`, `/lab_tests`) preserve their widget state across switches.
- **Snake/Camel Case Translation:** Models (`lib/models/doctor.dart`, etc.) accept both camelCase (from GraphQL) and snake_case (from REST) in `fromJson`, while `toJson` serializes to snake_case for REST payloads.

## Layers

**Presentation Layer (`lib/screens/`, `lib/widgets/`):**
- Purpose: Renders responsive admin UI, dialogs, and neumorphic components.
- Location: `lib/screens/` (feature-grouped) and `lib/widgets/` (shared).
- Contains: `ConsumerWidget`/`ConsumerStatefulWidget` screens, modal dialogs (`widgets/*_dialog.dart`), and reusable UI (`NeumorphicCard`, `AdminStatCard`, `NeumorphicLoader`, `CustomDropdown`).
- Depends on: `lib/providers/*.dart`, `lib/models/*.dart`, `lib/themes/app_theme.dart`, `go_router`.
- Used by: `lib/routes/app_router.dart`.

**Navigation Layer (`lib/routes/`):**
- Purpose: Defines route tree, auth-based redirects, and persistent shell layout.
- Location: `lib/routes/app_router.dart`.
- Contains: `routerProvider` (`Provider<GoRouter>`).
- Depends on: `lib/providers/auth_provider.dart`, `lib/screens/**`.
- Used by: `ManjuAdminApp` in `lib/main.dart`.

**State Management Layer (`lib/providers/`, `lib/notifiers/`):**
- Purpose: Bridges UI and services; holds in-memory `AsyncValue<List<T>>` lists and updates them optimistically or from backend responses after mutations.
- Location: `lib/providers/*.dart` and `lib/notifiers/*.dart`.
- Contains: Thin provider declarations (`lib/providers/*.dart`) and `AsyncNotifier`/`Notifier` classes (`lib/notifiers/*.dart`).
- Depends on: `lib/services/*.dart`, `lib/models/*.dart`, `shared_preferences` (in `AuthNotifier`).
- Used by: `lib/screens/**`, `lib/routes/app_router.dart`.

**Service & Network Layer (`lib/services/`):**
- Purpose: Encapsulates HTTP/GraphQL communication and error normalization.
- Location: `lib/services/api_client.dart` and `lib/services/*_service.dart`.
- Contains: `ApiClient` singleton and domain service classes (`DoctorService`, `AppointmentService`, `LabBookingService`, `LabTestService`).
- Depends on: `dio`, `graphql_flutter`, `pretty_dio_logger`, `lib/models/*.dart`.
- Used by: `lib/notifiers/*.dart`.

**Model Layer (`lib/models/`):**
- Purpose: Defines strongly-typed domain entities.
- Location: `lib/models/*.dart`.
- Contains: `Doctor`, `Appointment`, `LabBooking`, `LabTest`.
- Depends on: `dart:typed_data` (where binary image bytes are held, e.g., `Doctor.profilePicture`).
- Used by: `lib/services/*.dart`, `lib/notifiers/*.dart`, `lib/screens/**`.

## Data Flow

### Primary Request Path (Read / List)

1. Screen watches a provider (e.g., `ref.watch(doctorProvider)` in `lib/screens/dashboard/dashboard_screen.dart:19`).
2. `DoctorNotifier.build()` (`lib/notifiers/doctor_notifier.dart:12`) instantiates `DoctorService()` and calls `_fetchDoctors()`.
3. `DoctorService.getDoctors()` (`lib/services/doctor_service.dart:26`) executes a GraphQL `QueryOptions` with `FetchPolicy.noCache` against `ApiClient().graphQLClient`.
4. Response JSON list is mapped via `Doctor.fromJson` and emitted as `AsyncValue.data(List<Doctor>)` to watching widgets.

### Mutation Flow (Create / Update / File Upload)

1. User submits a dialog form (e.g., `AddDoctorDialog` or `AddAppointmentDialog`).
2. Screen invokes a notifier method via `ref.read(doctorProvider.notifier).addDoctor(...)`.
3. For walk-in bookings (`AppointmentNotifier.addAppointment` in `lib/notifiers/appointment_notifier.dart:17` and `LabBookingNotifier.addLabBooking` in `lib/notifiers/lab_booking_notifier.dart:17`), if `userId` is not a UUID, the notifier first calls `_service.createGuestUser(...)` via REST `POST /api/users/create` to obtain a patient UUID.
4. Service sends REST request (`POST`/`PUT`/`PATCH`/`DELETE`) via `Dio` and optionally a `MultipartFile` upload (`POST .../upload-image`, `upload-prescription`, or `upload-report`).
5. Notifier updates `state = AsyncValue.data([...])` in memory without re-fetching the entire list.

**State Management:**
- Auth state (`bool`) is managed by `AuthNotifier` (`lib/notifiers/auth_notifier.dart`), which reads/writes `'access_token'` in `SharedPreferences` and updates `ApiClient().setToken(token)` / `clearToken()`.
- Domain collections are held in Riverpod `AsyncNotifier<List<T>>` instances and mutated locally upon successful service calls.

## Key Abstractions

**`ApiClient` Singleton:**
- Purpose: Centralizes base URL switching (`kReleaseMode` vs `localhost:8000`), auth header injection, `Dio` logging, and `GraphQLClient` configuration.
- Examples: `lib/services/api_client.dart`
- Pattern: Factory singleton (`ApiClient._internal()`).

**`AsyncNotifier` + `Service` Pair:**
- Purpose: Separates Riverpod state lifecycle from network transport.
- Examples: `lib/notifiers/doctor_notifier.dart` + `lib/services/doctor_service.dart`, `lib/notifiers/lab_test_notifier.dart` + `lib/services/lab_test_service.dart`.
- Pattern: One `Provider` file (`lib/providers/*_provider.dart`), one `Notifier` file (`lib/notifiers/*_notifier.dart`), and one `Service` file (`lib/services/*_service.dart`) per domain.

**Neumorphic UI Primitives:**
- Purpose: Consistent tactile beige/green visual language across cards, stat tiles, dropdowns, and shimmer loaders.
- Examples: `lib/widgets/neumorphic_card.dart`, `lib/widgets/admin_stat_card.dart`, `lib/widgets/neumorphic_loader.dart`, `lib/widgets/custom_dropdown.dart`.
- Pattern: Stateless/Stateful composition over `AppTheme` color tokens.

## Entry Points

**Application Entry:**
- Location: `lib/main.dart`
- Triggers: Flutter engine startup (`main()`).
- Responsibilities: Calls `ApiClient().initialize()`, mounts `ProviderScope` with `ManjuAdminApp`, and binds `MaterialApp.router` to `routerProvider`.

**Router Entry:**
- Location: `lib/routes/app_router.dart`
- Triggers: Initial navigation (`initialLocation: '/dashboard'`) and `authProvider` state changes.
- Responsibilities: Redirects unauthenticated users to `/login` and authenticated users away from `/login` to `/dashboard`.

## Architectural Constraints

- **Single-threaded Dart Isolate:** All UI, state, and network callbacks run on the main isolate; heavy operations (e.g., CSV export or image picking) must remain async.
- **Global Singleton State (`ApiClient`):** `ApiClient` (`lib/services/api_client.dart:8`) holds mutable `_dio`, `_graphQLClient`, and `_authToken` fields reassigned on `initialize(token: ...)`.
- **Auth Initialization Race:** `AuthNotifier.build()` (`lib/notifiers/auth_notifier.dart:7`) returns `false` synchronously while firing `_checkLoginStatus()` asynchronously without awaiting it, causing an initial redirect to `/login` before `SharedPreferences` resolves.

## Anti-Patterns

### Caching `ApiClient().dio` / `graphQLClient` in Service Fields

**What happens:** Domain services store `final Dio _dio = ApiClient().dio;` and `final GraphQLClient _graphQLClient = ApiClient().graphQLClient;` as instance fields (`lib/services/doctor_service.dart:8-9`, `lib/services/appointment_service.dart:8-9`, `lib/services/lab_booking_service.dart:7`, `lib/services/lab_test_service.dart:7-8`). Because `ApiClient.initialize()` replaces `_dio` and `_graphQLClient` with new instances on login/logout (`lib/services/api_client.dart:29-61`), any service instantiated before `setToken()` retains a stale unauthenticated client.
**Why it's wrong:** Requests made by a pre-login service instance lack the `Authorization: Bearer` header after login.
**Do this instead:** Access `ApiClient().dio` and `ApiClient().graphQLClient` via getters on each call, or update the existing `Dio` headers / `GraphQLClient` link in place rather than reassigning the client instances.

### Inconsistent GraphQL Transport & Error Swallowing in Notifiers

**What happens:** `LabBookingService.getLabBookings` (`lib/services/lab_booking_service.dart:28`) posts GraphQL queries raw via `_dio.post('/graphql', ...)`, whereas `DoctorService`, `AppointmentService`, and `LabTestService` use `_graphQLClient.query(...)`. Additionally, `DoctorNotifier`, `AppointmentNotifier`, and `LabBookingNotifier` catch mutation errors and only `debugPrint(...)` them, whereas `LabTestNotifier` (`lib/notifiers/lab_test_notifier.dart:26`) uses `rethrow`.
**Why it's wrong:** UI callers awaiting `DoctorNotifier.addDoctor` or `AppointmentNotifier.addAppointment` cannot distinguish success from failure and may close dialogs or show success feedback on failed requests.
**Do this instead:** Standardize GraphQL reads on `ApiClient().graphQLClient` and `rethrow` service exceptions from all notifiers so screens can surface errors to the user.

### Unencrypted Credential Persistence

**What happens:** `LoginScreen` (`lib/screens/auth/login_screen.dart:75-76`) stores `'saved_email'` and `'saved_password'` in plaintext inside `SharedPreferences` when "Remember me" is checked.
**Why it's wrong:** `SharedPreferences` is unencrypted on disk/web localStorage, exposing admin credentials.
**Do this instead:** Persist only the session token or use platform secure storage (`flutter_secure_storage`) if credential caching is required.

## Error Handling

**Strategy:** Centralized error string extraction in `ApiClient.handleError(dynamic error)` (`lib/services/api_client.dart:78-88`), handling `DioException` (extracting `response.data['message']`) and `OperationException` (extracting `graphqlErrors.first.message`).

**Patterns:**
- Services wrap `Dio` and `GraphQL` calls in `try/catch` and throw `Exception(ApiClient().handleError(e))`.
- `LabTestNotifier` logs with `debugPrint` and `rethrow`s; other domain notifiers catch and `debugPrint` without rethrowing.

## Cross-Cutting Concerns

**Logging:** `PrettyDioLogger` interceptor attached to `Dio` in `lib/services/api_client.dart:39-47` logs request/response headers and bodies; notifiers use `debugPrint` for caught exceptions.
**Validation:** Form-level validation inside screen/dialog widgets (e.g., non-empty checks in `LoginScreen._handleLogin` at `lib/screens/auth/login_screen.dart:58`, UUID regex checks in `AppointmentNotifier` and `LabBookingNotifier`).
**Authentication:** Bearer JWT stored under `'access_token'` in `SharedPreferences` by `AuthNotifier` (`lib/notifiers/auth_notifier.dart:36`), injected into both `Dio` default headers and `GraphQLClient` `AuthLink` via `ApiClient.setToken()`, and enforced on routes by `routerProvider.redirect` (`lib/routes/app_router.dart:18-25`).

---

*Architecture analysis: 2026-12-01*
