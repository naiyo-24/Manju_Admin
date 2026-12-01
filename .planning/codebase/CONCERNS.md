---
last_mapped_commit: ae6d2fdabaf1a67d0e042616cf22b773fa172615
last_mapped_at: 2026-12-01
---
</Testing Patterns>
<Codebase Concerns>
**Analysis Date:** 2026-12-01

## Tech Debt

**Stale Client Instances & Missing Provider Invalidation on Logout:**
- Issue: `ApiClient.setToken()` and `ApiClient.clearToken()` re-instantiate `_dio` and `_graphQLClient`, but service classes cache `final Dio _dio = ApiClient().dio;` and `final GraphQLClient _graphQLClient = ApiClient().graphQLClient;` as `final` fields at construction time. Additionally, `AuthNotifier.logout()` clears the token without invalidating Riverpod data providers, leaving stale data and stale HTTP/GraphQL clients in memory across sessions.
- Files: `lib/services/api_client.dart`, `lib/services/doctor_service.dart`, `lib/services/appointment_service.dart`, `lib/services/lab_booking_service.dart`, `lib/services/lab_test_service.dart`, `lib/notifiers/auth_notifier.dart`
- Impact: Requests made after login/logout or token refresh can use an unauthenticated or previously authenticated client instance, and previous admin data can remain visible in memory after logout.
- Fix approach: Expose `Dio` and `GraphQLClient` via getters on `ApiClient` (or inject them via Riverpod providers) instead of caching them as `final` fields on service instances, and invalidate `doctorProvider`, `appointmentProvider`, `labBookingProvider`, and `labTestProvider` in `AuthNotifier.logout()`.

**Inconsistent GraphQL Execution Across Services:**
- Issue: `LabBookingService.getLabBookings()` posts raw GraphQL query strings via `_dio.post('/graphql', ...)` while `DoctorService`, `AppointmentService`, and `LabTestService` use `GraphQLClient.query()`.
- Files: `lib/services/lab_booking_service.dart`, `lib/services/doctor_service.dart`, `lib/services/appointment_service.dart`, `lib/services/lab_test_service.dart`
- Impact: Divergent error handling and response parsing paths between `DioException` and `OperationException`.
- Fix approach: Standardize all GraphQL queries on `GraphQLClient` (or standardize all endpoints on a single client).

**Duplicated Guest User Creation & UUID Validation:**
- Issue: `createGuestUser(String name, String phone)` is duplicated verbatim in two services, and the UUID regex check for distinguishing UUIDs from phone numbers is duplicated across two notifiers.
- Files: `lib/services/appointment_service.dart`, `lib/services/lab_booking_service.dart`, `lib/notifiers/appointment_notifier.dart`, `lib/notifiers/lab_booking_notifier.dart`
- Impact: Changes to guest user creation payload or validation must be maintained in multiple places.
- Fix approach: Extract a shared `UserService` (or method on a shared repository) and a shared UUID validation helper.

**Unused Dependencies in `pubspec.yaml`:**
- Issue: `http` (`^1.6.0`) and `uuid` (`^4.6.0`) are declared in `pubspec.yaml` but are not imported anywhere in `lib/`.
- Files: `pubspec.yaml`
- Impact: Unnecessary dependency footprint and lockfile maintenance.
- Fix approach: Remove `http` and `uuid` from `pubspec.yaml` if not needed.

**Stubbed Medicine Delivery Screen:**
- Issue: `MedicineDeliveryScreen` is a static prototype with hardcoded mock orders (`Order #MMD-001` through `004`), two `// TODO` comments (`Handle saving the medicine`, `Implement CSV download`), and its route branch is commented out in `app_router.dart`.
- Files: `lib/screens/medicines/medicine_delivery_screen.dart`, `lib/routes/app_router.dart`
- Impact: Dead UI code in the repository that cannot be reached by users.
- Fix approach: Either wire `MedicineDeliveryScreen` to a backend service/notifier and enable its route, or move it out of `lib/screens/` until implementation begins.

## Known Bugs

**Silent Mutation Failures in Notifiers:**
- Issue: `DoctorNotifier`, `AppointmentNotifier`, and `LabBookingNotifier` catch exceptions in mutation methods (`addDoctor`, `updateDoctor`, `deleteDoctor`, `addAppointment`, `updateAppointment`, `deleteAppointment`, `addLabBooking`, `updateLabBooking`, `deleteLabBooking`, `uploadReport`) and only call `debugPrint(...)` without `rethrow` or updating `state` to `AsyncValue.error`. (Only `LabTestNotifier` properly uses `rethrow`.)
- Files: `lib/notifiers/doctor_notifier.dart`, `lib/notifiers/appointment_notifier.dart`, `lib/notifiers/lab_booking_notifier.dart`, `lib/notifiers/lab_test_notifier.dart`
- Impact: When a backend mutation fails (network error, validation error, 401/500), the UI receives no exception, dialogs close normally, and users receive no error feedback.
- Fix approach: Add `rethrow` in every catch block (matching `lib/notifiers/lab_test_notifier.dart`) and ensure calling dialogs/screens catch and display errors via `SnackBar` or inline error banners.

**Startup Auth Redirect Flash:**
- Issue: `AuthNotifier.build()` calls `_checkLoginStatus()` asynchronously without awaiting and synchronously returns `false`.
- Files: `lib/notifiers/auth_notifier.dart`, `lib/routes/app_router.dart`
- Impact: On app launch, `routerProvider` evaluates `authState == false` and redirects authenticated users to `/login` before `SharedPreferences` resolves and flips state back to `true`.
- Fix approach: Use an `AsyncNotifier<bool>` (or an explicit loading/initializing auth state) so `GoRouter.redirect` waits until token hydration completes before routing.

**Missing Logout Button on Mobile/Narrow Viewports:**
- Issue: The logout `IconButton` is only rendered inside the desktop `NavigationRail` (`MediaQuery.of(context).size.width >= 800`) and is omitted from the mobile `NavigationBar` layout.
- Files: `lib/screens/dashboard/dashboard_shell.dart`
- Impact: Users on mobile devices or narrow windows (< 800px) have no UI control to log out.
- Fix approach: Add a logout action to the mobile `AppBar` or a shared shell header/menu available across all screen widths.

## Security Considerations

**Plaintext Password & JWT Storage in `SharedPreferences`:**
- Risk: When "Remember Me" is checked, `LoginScreen` writes the user's raw `saved_password` and `saved_email` to `SharedPreferences`. `AuthNotifier` also stores the JWT `access_token` in `SharedPreferences`. `SharedPreferences` stores data in plaintext on disk (XML on Android, plist on iOS/macOS, `localStorage` on web).
- Files: `lib/screens/auth/login_screen.dart`, `lib/notifiers/auth_notifier.dart`
- Current mitigation: None; credentials are stored unencrypted.
- Recommendations: Remove `saved_password` persistence entirely (rely on session tokens/refresh tokens instead of storing raw passwords), and migrate `access_token` storage to `flutter_secure_storage` (Keychain/Keystore).

**Unconditional `PrettyDioLogger` in Release Builds:**
- Risk: `ApiClient.initialize()` unconditionally attaches `PrettyDioLogger` with `requestHeader: true`, `requestBody: true`, and `responseBody: true` without checking `kDebugMode`.
- Files: `lib/services/api_client.dart`
- Current mitigation: None.
- Recommendations: Guard `PrettyDioLogger` behind `if (kDebugMode)` so `Authorization` bearer tokens, admin login passwords, and patient medical/PII payloads are not written to device logs in release builds.

**Cleartext HTTP Base URL in Non-Release Mode:**
- Risk: `ApiClient.baseUrl` falls back to `http://localhost:8000` whenever `!kReleaseMode`.
- Files: `lib/services/api_client.dart`
- Current mitigation: Uses `https://newappbackend.manjumedicalstores.com` when `kReleaseMode` is true.
- Recommendations: Ensure staging/profile builds use HTTPS or `--dart-define` environment configuration rather than hardcoding URLs on `kReleaseMode`.

## Performance Bottlenecks

**Unpaginated GraphQL Collection Queries:**
- Problem: `getDoctors`, `getAppointments`, `getLabBookings`, and `getLabTests` fetch entire tables in a single request with `FetchPolicy.noCache` and no `limit`/`offset` or cursor pagination.
- Files: `lib/services/doctor_service.dart`, `lib/services/appointment_service.dart`, `lib/services/lab_booking_service.dart`, `lib/services/lab_test_service.dart`
- Cause: Backend queries accept at most an optional `status` filter and return all rows.
- Improvement path: Add server-side pagination and search/filter parameters to GraphQL queries and wire incremental loading in list screens.

**Sequential N+1 HTTP Requests on CSV Bulk Import:**
- Problem: `_handleBulkImport` iterates row-by-row and `await`s `notifier.addLabTest(test)` sequentially for each CSV row.
- Files: `lib/screens/lab_tests/lab_tests_screen.dart`
- Cause: No batch import endpoint; each row triggers an individual `POST /api/admin/lab-catalog/` and a full Riverpod list copy.
- Improvement path: Add a bulk-import API endpoint or batch requests with bounded concurrency and update notifier state once after completion.

## Fragile Areas

**Global `Backspace` Key Interception:**
- Files: `lib/screens/dashboard/dashboard_shell.dart`
- Why fragile: `Focus(autofocus: true, onKeyEvent: ...)` intercepts `LogicalKeyboardKey.backspace` whenever `FocusManager.instance.primaryFocus == node` to switch tabs or open the exit confirmation dialog.
- Safe modification: Restrict back/exit handling to `PopScope` (or platform-specific shortcuts) so desktop/web users pressing Backspace after blurring a field do not accidentally trigger app exit dialogs.
- Test coverage: None.

**Global Mutable Singleton `ApiClient`:**
- Files: `lib/services/api_client.dart`, `lib/main.dart`
- Why fragile: All services read from `ApiClient()` singleton initialized imperatively in `main.dart`, making client lifecycle dependent on call order and preventing isolated testing.
- Safe modification: Provide `ApiClient`, `Dio`, and `GraphQLClient` through Riverpod providers (`Provider<ApiClient>`) so services can be constructed with injected dependencies.
- Test coverage: None.

## Scaling Limits

**Client-Side Dashboard & Screen Aggregations:**
- Current capacity: Suitable for small datasets (dozens to low hundreds of records).
- Limit: `DashboardScreen`, `AppointmentsScreen`, and `LabBookingsScreen` compute counts (`PENDING_CONFIRMATION`, `COMPLETED`, `REPORT_READY`) by downloading all records and filtering in Dart memory.
- Scaling path: Expose dedicated summary/count endpoints or GraphQL aggregate fields so dashboard metrics do not require fetching full booking histories.

## Dependencies at Risk

**Overlapping Network Packages:**
- Risk: `pubspec.yaml` includes three HTTP/network packages (`graphql_flutter: ^5.3.0`, `dio: ^5.11.0`, `http: ^1.6.0`), with `http` unused and `dio` duplicating GraphQL transport in `LabBookingService`.
- Impact: Larger binary size and inconsistent interceptor/auth behavior.
- Migration plan: Remove `http` and route all GraphQL calls through `GraphQLClient` (or consolidate on `Dio`).

## Missing Critical Features

**Medicine Delivery Module:**
- Problem: `MedicineDeliveryScreen` is an unimplemented UI stub and its route is commented out in `app_router.dart`.
- Blocks: Managing medicine delivery orders from the admin portal.

**Mobile Logout Flow:**
- Problem: No logout button or profile menu exists in the `< 800px` `DashboardShell` layout.
- Blocks: Switching accounts or logging out on mobile devices.

## Test Coverage Gaps

**Entire Application Lacks Functional Tests:**
- What's not tested: Authentication (`AuthNotifier`, `LoginScreen`), all CRUD notifiers (`DoctorNotifier`, `AppointmentNotifier`, `LabBookingNotifier`, `LabTestNotifier`), all API services, JSON serialization in `lib/models/`, CSV import/export, and `GoRouter` auth redirects.
- Files: `test/widget_test.dart` (currently contains only a 10-line placeholder `App initialization test` asserting `findsNothing`)
- Risk: Regressions in API parsing, silent error swallowing, or auth routing go undetected until manual testing.
- Priority: High

---

*Concerns audit: 2026-12-01*
