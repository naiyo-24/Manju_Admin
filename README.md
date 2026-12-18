# Manju Medical Admin Panel

The **Manju Medical Admin Panel** is a cross-platform Flutter administrative dashboard (Web, macOS, Windows, Android, iOS) for managing clinic, diagnostic lab, pharmacy, and hospital operations.

It connects to a **FastAPI + Strawberry GraphQL** backend with multi-tenant JWT authentication, real-time WebSocket alerts, server-side search and auto-pagination, and responsive neumorphic UI.

> **Security Note:** All environment URLs, tokens, credentials, and tenant identifiers shown in this document are placeholders. Never commit real secrets, JWTs, or `.env` credentials to version control.

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Navigation & Authentication Flow](#navigation--authentication-flow)
3. [Core Modules & Features](#core-modules--features)
   - [Application Management](#application-management)
   - [Outdoor & Indoor Screen Management](#outdoor--indoor-screen-management)
   - [Real-Time Alerts, Notifications & Updates](#real-time-alerts-notifications--updates)
4. [Data & Workflow Diagrams](#data--workflow-diagrams)
   - [Doctor Departments, Live Chamber & Availability](#doctor-departments-live-chamber--availability)
   - [Real-Time Order & Appointment Lifecycle](#real-time-order--appointment-lifecycle)
   - [Outdoor & Indoor Cross-Screen Sync](#outdoor--indoor-cross-screen-sync)
   - [Core Domain Model](#core-domain-model)
5. [Project Structure](#project-structure)
6. [Technology Stack](#technology-stack)
7. [API Integration Summary](#api-integration-summary)
8. [Getting Started](#getting-started)

---

## Architecture Overview

The application follows a layered feature-first architecture powered by **Riverpod** (`AsyncNotifier` / `Notifier`), **`go_router`** (`StatefulShellRoute.indexedStack`), **Dio** (REST, multipart uploads, authenticated downloads), and **`graphql_flutter`** (`DioLink`).

```mermaid
flowchart TD
    UI["Flutter UI Layer (Screens & ResponsiveSplitPane)"] --> State["Riverpod State Layer (Providers & AsyncNotifiers)"]
    State --> Services["Service Layer (REST + GraphQL Services)"]
    Services --> ApiClient["ApiClient Singleton (Dio + GraphQLClient)"]
    ApiClient --> AuthInterceptor["Auth & Error Interceptors (Bearer JWT + 401 Handler)"]
    AuthInterceptor --> BackendREST["FastAPI REST API (/api/*)"]
    AuthInterceptor --> BackendGQL["Strawberry GraphQL (/graphql)"]
    WS["WebSocket Listener (/ws/admin/medicine-orders)"] --> AlertProvider["MedicineOrderAlertProvider + Audio/Toast"]
    AlertProvider --> State
```

### Key Architectural Patterns

- **Responsive Split-Pane Editing (`ResponsiveSplitPane`)**: On wide screens (`>= 850px`), editing a record slides the list pane to the left and opens the edit form inline on the right; on mobile (`< 850px`), it opens a modal dialog.
- **Server-Side Search & Scroll Auto-Pagination**: Large datasets (Lab Tests, Doctors, Appointments, Lab Bookings, Notifications, Testimonials, and Dr. in Chamber) load in batches of 20 on scroll, display total DB counts in KPI cards, and debounce search queries (`350ms`) to the backend.
- **Pull-to-Refresh**: All major list screens support `RefreshIndicator` to resynchronize with the server.
- **Idempotent State Updates**: Notifiers deduplicate records by `id` before prepending/inserting so REST responses and WebSocket broadcasts never create duplicate rows.

---

## Navigation & Authentication Flow

`AppRouter` guards all routes with `AuthNotifier`. Unauthenticated users are redirected to `/login`; authenticated users are routed into `DashboardShell` containing 17 `StatefulShellBranch` routes.

```mermaid
flowchart LR
    Start["App Launch (/splash)"] --> CheckAuth{"Valid Admin Session?"}
    CheckAuth -- "No" --> Login["Login Screen (/login)"]
    Login --> Submit["POST /api/auth/admin-login"]
    Submit -- "200 OK (JWT Stored)" --> Shell["DashboardShell (StatefulShellRoute)"]
    CheckAuth -- "Yes" --> Shell

    Shell --> AppGroup["Application Section"]
    Shell --> OutdoorGroup["Outdoor Screen Management"]
    Shell --> IndoorGroup["Indoor Screen Management"]

    Api401["Any 401 Unauthorized"] --> ClearSession["Clear Session + Reset Providers"]
    ClearSession --> Login
```

### Sidebar Route Map

| Section | Label | Route Path | Branch Index |
| :--- | :--- | :--- | :---: |
| **Application** | Overview | `/` | 0 |
| **Application** | Doctors | `/doctors` | 1 |
| **Application** | Dr. Department | `/doctor-departments` | 15 |
| **Application** | Dr. in Chamber | `/doctors-in-chamber` | 16 |
| **Application** | User Appointment | `/appointments` | 2 |
| **Application** | User Lab Booking | `/lab-bookings` | 3 |
| **Application** | Lab Tests | `/lab-tests` | 4 |
| **Application** | User Medicine Order | `/medicine-orders` | 12 |
| **Application** | Testimonials | `/testimonials` | 5 |
| **Application** | Ad Banners | `/ad-banners` | 14 |
| **Application** | Notifications | `/notifications` | 13 |
| **Outdoor Screen Management** | Departments | `/outdoor/departments` | 6 |
| **Outdoor Screen Management** | Lab Tests | `/outdoor/lab-tests` | 7 |
| **Outdoor Screen Management** | Doctors | `/outdoor/doctors` | 8 |
| **Indoor Screen Management** | Departments | `/indoor/departments` | 9 |
| **Indoor Screen Management** | Lab Tests | `/indoor/lab-tests` | 10 |
| **Indoor Screen Management** | Doctors | `/indoor/doctors` | 11 |

---

## Core Modules & Features

### Application Management

- **Overview Dashboard (`DashboardScreen`)**: Displays live KPI cards (total doctors, pending appointments, lab bookings, etc.), recent activity feed, and quick navigation.
- **Doctors (`DoctorBookingsScreen`)**:
  - Paginated doctor directory with total DB count and CSV export.
  - Add/Edit form with dynamic **Dr. Department** selection (`department_id`), `qualification`, multi-entry **Hospitals** capsule list (`hospitals`), `available_at` checkboxes (`RATANPUR`, `BERABERI`), fee, experience, about, and photo upload.
  - Live mutually-exclusive **Beraberi / Ratanpur** chamber status toggles directly on each doctor card (`PATCH /api/admin/doctors/{id}/chamber`).
- **Dr. Department (`DoctorDepartmentsScreen`)**:
  - Create, edit, toggle active status, reorder, and delete doctor departments (`GET/POST/PATCH/DELETE /api/admin/departments`).
  - Curated Material icon selector (`icon_key`) rendered dynamically in both the admin panel and mobile client.
- **Dr. in Chamber (`DoctorInChamberScreen`)**:
  - Clickable **Beraberi** and **Ratanpur** KPI filter cards (Beraberi selected by default).
  - Global search across active chamber doctors and filtered **CSV export** per location.
- **User Appointment (`AppointmentsScreen`)**:
  - View, create, edit, filter by doctor/status, search by patient name, and delete appointments.
  - Resolves patient phone numbers via user lookup (`GET /api/users/{id}`) or creates walk-in profiles when booking by phone.
  - Upload and download authenticated prescription PDFs/images.
- **User Lab Booking (`LabBookingsScreen`)**:
  - Manage single-test and health-package bookings, status transitions, patient phone resolution, and PDF/image lab report uploads.
- **Lab Tests (`LabTestsScreen`)**:
  - Paginated catalog (1,200+ items) with server-side debounced search, single test / package support, CSV export, and cross-sync toggles.
- **User Medicine Order (`MedicineOrdersScreen`)**:
  - Accept, update status, inspect prescriptions, and delete medicine orders with real-time WebSocket incoming order alerts.
- **Testimonials (`TestimonialsScreen`)**:
  - Paginated customer testimonials with visibility toggle, author photo upload, and CRUD operations.
- **Ad Banners (`AdBannersScreen`)**:
  - Upload banner images (`POST /api/admin/banners/upload` multipart), edit title, toggle `is_active`, and delete banners.

### Outdoor & Indoor Screen Management

Dedicated management views for **Departments (Categories)**, **Lab Tests**, and **Doctors** across both **Outdoor** and **Indoor** hospital screens:

- Upload screen-specific media (icons, disease/banner images).
- Toggle cross-screen synchronization so items can be published to or removed from the counterpart screen.
- Client-side and server-side search with responsive split-pane editing.

### Real-Time Alerts, Notifications & Updates

- **Live Medicine Order WebSocket**: Connects to `/ws/admin/medicine-orders?token=<ADMIN_ACCESS_TOKEN>`, plays an audio chime (`assets/sounds/`), displays a top slide-down toast (`TopToast`), and updates the notification bell badge (`MedicineOrderBellButton`).
- **Notifications Center (`NotificationsScreen`)**: Paginated feed of system notifications (`NEW_APPOINTMENT`, `NEW_LAB_BOOKING`, `NEW_MEDICINE_ORDER`) with read/unread state and detail inspection.
- **In-App Updater (`UpdateService` & `UpdateDialog`)**: Checks release metadata for newer app versions and surfaces release notes cleanly without exposing raw changelog URLs.

---

## Data & Workflow Diagrams

### Doctor Departments, Live Chamber & Availability

```mermaid
flowchart TD
    Dept["Dr. Department CRUD (/api/admin/departments)"] -->|"department_id + icon_key"| DocForm["Add / Edit Doctor Form"]
    DocForm -->|"qualification, hospitals, available_at, department_id"| DocAPI["POST / PATCH /api/admin/doctors"]
    DocAPI --> DocList["Doctor Directory Card"]

    DocList -->|"Toggle Beraberi ON"| ChamberB["PATCH /api/admin/doctors/{id}/chamber (BERABERI)"]
    DocList -->|"Toggle Ratanpur ON"| ChamberR["PATCH /api/admin/doctors/{id}/chamber (RATANPUR)"]
    DocList -->|"Toggle Both OFF"| ChamberOff["PATCH /api/admin/doctors/{id}/chamber (null)"]

    ChamberB --> LiveScreen["Dr. in Chamber Screen (Beraberi / Ratanpur Filter + CSV)"]
    ChamberR --> LiveScreen
    ChamberOff --> LiveScreen
```

### Real-Time Order & Appointment Lifecycle

```mermaid
sequenceDiagram
    participant App as Mobile / User App
    participant API as FastAPI Backend
    participant WS as Admin WebSocket
    participant Admin as Manju Admin Panel

    App->>API: Create Appointment / Lab Booking / Medicine Order
    API-->>WS: Push NEW_* Event (with id & reference_id)
    WS-->>Admin: Audio Alert + TopToast + Deduplicated State Prepend
    Admin->>API: PATCH status / Upload Prescription or Report / Accept Order
    API-->>App: Push *_updated real-time event
```

### Outdoor & Indoor Cross-Screen Sync

```mermaid
flowchart LR
    AppCat["Application Catalog (Doctors / Lab Tests)"] -->|"Sync Toggle"| Outdoor["Outdoor Screen Management"]
    AppCat -->|"Sync Toggle"| Indoor["Indoor Screen Management"]
    Outdoor <-->|"Cross-Sync Toggle (Enable / Disable)"| Indoor
    Outdoor -->|"Deleted on Outdoor"| DisableSync["Reset Counterpart Sync State"]
    Indoor -->|"Deleted on Indoor"| DisableSync
```

### Core Domain Model

```mermaid
erDiagram
    DOCTOR_DEPARTMENT ||--o{ DOCTOR : categorizes
    DOCTOR ||--o{ APPOINTMENT : attends
    USER ||--o{ APPOINTMENT : books
    USER ||--o{ LAB_BOOKING : books
    USER ||--o{ MEDICINE_ORDER : places
    LAB_TEST ||--o{ LAB_BOOKING : included_in

    DOCTOR_DEPARTMENT {
        string id PK
        string name
        string key
        string icon_key
        bool is_active
        int sort_order
    }

    DOCTOR {
        string id PK
        string department_id FK
        string name
        string specialty_key
        string qualification
        list hospitals
        list available_at
        string chamber_location
        bool is_in_chamber
        int fee
    }
```

---

## Project Structure

```text
lib/
├── main.dart                         # App bootstrap & ProviderScope
├── routes/app_router.dart            # GoRouter with 17 StatefulShellBranch routes & auth guard
├── themes/app_theme.dart             # Neumorphic cream & green design tokens
├── utils/
│   ├── csv_export_helper.dart        # Shared CSV export utility
│   └── date_utils.dart               # Date formatting helpers
├── models/                           # Immutable data models & JSON mappers
│   ├── ad_banner.dart
│   ├── app_notification.dart
│   ├── appointment.dart
│   ├── doctor.dart
│   ├── doctor_department.dart
│   ├── lab_booking.dart
│   ├── lab_test.dart
│   ├── medicine_order.dart
│   ├── outdoor_models.dart
│   └── testimonial.dart
├── providers/                        # Riverpod providers (state, filters, pagination, WS alerts)
├── notifiers/                        # AsyncNotifier / Notifier business logic & deduplication
│   └── outdoor/                      # Modular Outdoor/Indoor notifiers & sync tracker
├── services/                         # Dio REST, GraphQL queries, WebSocket & update services
│   ├── api_client.dart               # Singleton Dio + GraphQLClient + Auth/401 interceptors
│   ├── ad_banner_service.dart
│   ├── appointment_service.dart
│   ├── doctor_department_service.dart
│   ├── doctor_service.dart
│   ├── lab_booking_service.dart
│   ├── lab_test_service.dart
│   ├── medicine_order_service.dart
│   ├── notification_service.dart
│   ├── outdoor_service.dart
│   ├── testimonial_service.dart
│   └── update_service.dart
├── widgets/                          # Shared neumorphic UI components
│   ├── admin_app_bar.dart
│   ├── admin_stat_card.dart
│   ├── client_search_bar.dart
│   ├── custom_dropdown.dart
│   ├── error_feedback.dart
│   ├── logout_dialog.dart
│   ├── medicine_order_bell_button.dart
│   ├── neumorphic_card.dart
│   ├── neumorphic_loader.dart
│   ├── responsive_split_pane.dart
│   ├── top_toast.dart
│   └── update_dialog.dart
└── screens/                          # Feature screens & responsive edit dialogs
    ├── ad_banners/
    ├── appointments/
    ├── auth/
    ├── common/
    ├── dashboard/
    ├── doctor_departments/
    ├── doctor_in_chamber/
    ├── doctors/
    ├── lab_bookings/
    ├── lab_tests/
    ├── medicine_orders/
    ├── medicines/
    ├── notifications/
    ├── outdoor/                      # Shared Outdoor & Indoor management screens/dialogs
    ├── splash/
    └── testimonials/
```

---

## Technology Stack

- **Framework**: Flutter (Dart SDK `^3.12.2`)
- **State Management**: `flutter_riverpod` (`^3.4.2`)
- **Routing**: `go_router` (`^17.5.0`)
- **Networking**: `dio` (`^5.11.0`), `graphql_flutter` (`^5.3.0`), `http` (`^1.6.0`), `web_socket_channel` (`^3.0.3`), `pretty_dio_logger` (`^1.4.0`)
- **Storage & Files**: `shared_preferences`, `file_picker`, `image_picker`, `path_provider`, `open_filex`, `csv`
- **Media, Utilities & UI**: `shimmer`, `intl`, `uuid`, `crypto`, `package_info_plus`, `audioplayers`
- **Web Deployment**: Docker + Nginx (`Dockerfile`, `docker-compose.yml`, `nginx.conf`)

---

## API Integration Summary

All protected endpoints require `Authorization: Bearer <ADMIN_ACCESS_TOKEN>`. Relative media paths (e.g. `/uploads/...`) are resolved against the configured `<BASE_URL>`.

| Domain | Protocol | Key Operations |
| :--- | :--- | :--- |
| **Auth** | REST | `POST /api/auth/admin-login` |
| **Doctors** | GraphQL + REST | `getDoctors` (with `qualification`, `hospitals`, `availableAt`, `chamberLocation`, `isInChamber`, `department`), `POST/PATCH/DELETE /api/admin/doctors/*`, `PATCH /api/admin/doctors/{id}/chamber` |
| **Dr. Departments** | REST | `GET/POST /api/admin/departments`, `PATCH/DELETE /api/admin/departments/{id}` |
| **Appointments** | GraphQL + REST | `getAdminAppointments`, `POST/PATCH/DELETE /api/admin/appointments/*`, `POST .../upload-prescription` |
| **Lab Catalog & Bookings** | GraphQL + REST | `getLabCatalog`, `getAdminLabBookings`, `POST/PATCH/DELETE /api/admin/lab-bookings/*`, `POST .../upload-report` |
| **Medicine Orders** | REST + WS | `GET/POST/PATCH/DELETE /api/admin/medicine-orders/*`, `POST .../accept`, `WS /ws/admin/medicine-orders` |
| **Ad Banners** | REST | `GET /api/admin/banners/`, `POST /api/admin/banners/upload`, `PATCH/DELETE /api/admin/banners/{id}` |
| **Testimonials & Notifications** | REST | `GET/POST/PATCH/DELETE /api/admin/testimonials/*`, `GET /api/notifications` |
| **Outdoor / Indoor Screens** | REST | Dedicated endpoints for categories, lab tests, doctors, image uploads, and sync flags |

---

## Getting Started

1. **Prerequisites**:
   - Install the Flutter SDK (Dart `^3.12.2`).
   - Have a running instance of the Manju Medicine backend API.

2. **Install Dependencies**:
   ```bash
   flutter pub get
   ```

3. **Configure Backend Endpoint**:
   - Update the base URL configuration in [lib/services/api_client.dart](lib/services/api_client.dart) to point to your local development server (e.g., `http://localhost:<PORT>`) or production API (`https://<your-api-domain>`).
   - Never hardcode admin passwords, JWTs, or tenant UUIDs in source files.

4. **Verify & Run**:
   ```bash
   flutter analyze
   flutter run -d chrome
   ```

5. **Docker Web Build (Optional)**:
   ```bash
   docker compose up --build
   ```
