---
last_mapped_commit: ae6d2fdabaf1a67d0e042616cf22b773fa172615
last_mapped_at: 2026-12-01
---
# External Integrations

**Analysis Date:** 2026-12-01

## APIs & External Services

**Manju Medicine Backend (FastAPI + GraphQL):**
- Central backend service for authentication, doctors, appointments, lab test catalog, lab bookings, and guest user provisioning
  - Base URL (`lib/services/api_client.dart`): `https://newappbackend.manjumedicalstores.com` (release) / `http://localhost:8000` (debug)
  - GraphQL Endpoint: `$baseUrl/graphql`
  - SDK/Clients: `Dio` (`lib/services/api_client.dart`) for REST/multipart & raw GraphQL POST; `GraphQLClient` (`graphql_flutter`) with `HttpLink` + `AuthLink` for GraphQL queries
  - Auth: Bearer JWT token injected in `Authorization: Bearer <token>` header

**GraphQL Queries:**
- `GetDoctors` (`lib/services/doctor_service.dart`) - Fetches doctor catalog
- `GetAdminAppointments` (`lib/services/appointment_service.dart`) - Fetches appointments with optional `status` filter
- `GetLabCatalog` (`lib/services/lab_test_service.dart`) - Fetches lab tests and packages
- `GetAdminLabBookings` (`lib/services/lab_booking_service.dart`) - Fetches lab bookings via `Dio.post('/graphql')` with optional `status` filter

**REST Endpoints:**
- Auth (`lib/notifiers/auth_notifier.dart`):
  - `POST /api/auth/admin-login` - Admin email/password login returning `access_token`
- Users (`lib/services/appointment_service.dart`, `lib/services/lab_booking_service.dart`):
  - `POST /api/users/create` - Provisions walk-in guest user (`role: 'USER'`, `name`, `phone`)
- Doctors (`lib/services/doctor_service.dart`):
  - `POST /api/admin/doctors/` - Create doctor
  - `PUT /api/admin/doctors/{id}` - Update doctor
  - `DELETE /api/admin/doctors/{id}` - Delete doctor
  - `POST /api/admin/doctors/{id}/upload-image` - Multipart image upload (`profile.jpg`)
- Appointments (`lib/services/appointment_service.dart`):
  - `POST /api/appointments` - Create appointment
  - `PATCH /api/admin/appointments/{id}` - Update appointment status
  - `DELETE /api/admin/appointments/{id}` - Delete appointment
  - `POST /api/admin/appointments/{id}/upload-prescription` - Multipart PDF/file upload
- Lab Catalog (`lib/services/lab_test_service.dart`):
  - `POST /api/admin/lab-catalog/` - Create lab test
  - `PATCH /api/admin/lab-catalog/{id}` - Update lab test
  - `DELETE /api/admin/lab-catalog/{id}` - Delete lab test
- Lab Bookings (`lib/services/lab_booking_service.dart`):
  - `POST /api/lab-bookings` - Create lab booking
  - `PATCH /api/admin/lab-bookings/{id}` - Update lab booking status
  - `PATCH /api/lab-bookings/{id}/cancel` - Cancel lab booking
  - `POST /api/admin/lab-bookings/{id}/upload-report` - Multipart lab report PDF upload returning `report_url`

## Data Storage

**Databases:**
- None directly accessed by this client; all persistent domain data is managed by the Manju Medicine backend API

**Local Persistence:**
- `shared_preferences` (`lib/notifiers/auth_notifier.dart`) - Stores `access_token` JWT string locally on device/browser

**File Storage:**
- Backend-managed media and document storage via multipart upload endpoints:
  - Doctor profile images: `POST /api/admin/doctors/{id}/upload-image` (`lib/services/doctor_service.dart`)
  - Appointment prescriptions: `POST /api/admin/appointments/{id}/upload-prescription` (`lib/services/appointment_service.dart`)
  - Lab reports: `POST /api/admin/lab-bookings/{id}/upload-report` (`lib/services/lab_booking_service.dart`)

**Caching:**
- `GraphQLCache()` in-memory default cache initialized in `lib/services/api_client.dart`
- Queries in `DoctorService`, `AppointmentService`, and `LabTestService` explicitly bypass cache using `FetchPolicy.noCache`

## Authentication & Identity

**Auth Provider:**
- Custom JWT authentication against Manju Medicine backend (`/api/auth/admin-login`)
  - Implementation: `AuthNotifier` (`lib/notifiers/auth_notifier.dart`) authenticates with email/password, stores `access_token` in `SharedPreferences`, and calls `ApiClient().setToken(token)` to configure `Dio` headers and `GraphQLClient` `AuthLink`
  - Route Protection: `GoRouter` redirect guard in `lib/routes/app_router.dart` redirects unauthenticated users to `/login` and authenticated users away from `/login` to `/dashboard`

## Monitoring & Observability

**Error Tracking:**
- None (errors are caught in services, normalized via `ApiClient.handleError` in `lib/services/api_client.dart`, and surfaced in UI/state)

**Logs:**
- `PrettyDioLogger` interceptor attached to `Dio` in `lib/services/api_client.dart` (logs request headers/body, response body, and errors to console)

## CI/CD & Deployment

**Hosting:**
- Not configured in repository (Flutter client builds for Android, iOS, Web, macOS, Linux, Windows)

**CI Pipeline:**
- None detected (no `.github/workflows/` or CI config files present)

## Environment Configuration

**Required env vars:**
- None; backend URL is hardcoded via `kReleaseMode` in `lib/services/api_client.dart`

**Secrets location:**
- No `.env` or secret files detected in repository; admin JWT is obtained at runtime via `/api/auth/admin-login` and stored in `SharedPreferences`

## Webhooks & Callbacks

**Incoming:**
- None (client-only Flutter application)

**Outgoing:**
- None

---

*Integration audit: 2026-12-01*
