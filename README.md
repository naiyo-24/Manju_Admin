# Manju Medical Admin Panel

The **Manju Medical Admin Panel** is a Flutter-based administrative dashboard for managing clinic and pharmacy operations—including doctors, patient appointments, laboratory tests/packages, lab bookings, and customer testimonials.

It integrates directly with the Manju Medicine backend (**FastAPI + GraphQL**) with strict multi-tenant and user-level JWT session isolation.

## 🚀 Features
- **Multi-Tenant Auth & Session Isolation**:
  - Admin login (`POST /api/auth/admin-login`) with optional **Remember Me** support.
  - Dynamic Bearer JWT attachment on all REST and GraphQL requests via `ApiClient`.
  - Global `401 Unauthorized` handling across Dio and GraphQL `ErrorLink`.
  - Complete session storage, GraphQL cache, and Riverpod provider reset on logout/login (with logout confirmation dialog).
- **Dashboard Overview**: Real-time summary stats (`AdminStatCard`), responsive recent activity cards, and adaptive navigation (`NavigationRail` on desktop/web; symmetric bottom bar and top-right logout on mobile).
- **Doctor Management**: View, add, edit (`PATCH`), delete, upload profile photos, and export CSV.
- **Appointment Management**: Book, view, edit (`PATCH`), update status, and delete appointments. Reuses existing customer accounts by phone (`GET /api/users?search=<phone>`) before creating walk-in profiles.
- **Lab Test Catalog**: Manage single tests and health packages (create, edit, delete, and export CSV) with responsive `NeumorphicCard`s.
- **Lab Bookings**: Create, view, edit (`PATCH`), update status, upload PDF/image lab reports, permanently delete (`DELETE /api/admin/lab-bookings/{id}`), and reuse existing customer profiles by phone.
- **Testimonials Management**: Create, edit (`PATCH`), toggle active visibility, upload author images, and delete customer testimonials.
- **Responsive Neumorphic UI**: Shared `AdminAppBar`, `LayoutBuilder`-adapted cards and dialogs, `BouncingScrollPhysics`, and `NeumorphicLoader` shimmer placeholders.

## 📂 Project Structure

The project uses a feature-first layout with **Riverpod** (`AsyncNotifierProvider`) and **`go_router`**.

```text
lib/
├── main.dart                     # Application entry point
├── routes/                       # Application routing & auth redirect (go_router)
│   └── app_router.dart
├── themes/                       # Global theming and colors (Neumorphic design system)
│   └── app_theme.dart
├── models/                       # Data models (REST + GraphQL JSON mapping)
│   ├── appointment.dart
│   ├── doctor.dart
│   ├── lab_booking.dart
│   ├── lab_test.dart
│   └── testimonial.dart
├── providers/                    # Riverpod providers
│   ├── appointment_provider.dart
│   ├── auth_provider.dart
│   ├── doctor_provider.dart
│   ├── lab_booking_provider.dart
│   ├── lab_test_provider.dart
│   └── testimonial_provider.dart
├── notifiers/                    # State management & business logic
│   ├── appointment_notifier.dart
│   ├── auth_notifier.dart
│   ├── doctor_notifier.dart
│   ├── lab_booking_notifier.dart
│   ├── lab_test_notifier.dart
│   └── testimonial_notifier.dart
├── services/                     # Network & API layer (Dio + GraphQL)
│   ├── api_client.dart           # Singleton HTTP/GraphQL client with dynamic auth & 401 handling
│   ├── appointment_service.dart
│   ├── doctor_service.dart
│   ├── lab_booking_service.dart
│   ├── lab_test_service.dart
│   └── testimonial_service.dart
├── widgets/                      # Shared reusable UI components
│   ├── admin_app_bar.dart
│   ├── admin_stat_card.dart
│   ├── custom_dropdown.dart
│   ├── logout_dialog.dart
│   ├── neumorphic_card.dart
│   └── neumorphic_loader.dart
└── screens/                      # Feature screens & dialogs
    ├── auth/                     # Admin Login Screen
    ├── dashboard/                # Overview Dashboard & Responsive Shell
    ├── doctors/                  # Doctors List, Details & Add/Edit Dialogs
    ├── appointments/             # Appointments List, Details & Add/Edit Dialogs
    ├── lab_tests/                # Lab Tests/Packages Catalog & Dialogs
    ├── lab_bookings/             # Lab Bookings, Report Upload & Add/Edit Dialogs
    ├── testimonials/             # Testimonials Management & Form Dialog
    └── medicines/                # Pharmacy/Medicine Inventory (Placeholder)
```

## 🛠️ Technology Stack
- **Framework**: Flutter (Dart)
- **State Management**: Riverpod (`flutter_riverpod`)
- **Routing**: `go_router`
- **Networking**: `dio`, `graphql_flutter`, `pretty_dio_logger`
- **Local Storage**: `shared_preferences` (session tokens & metadata)
- **Files & Media**: `file_picker`, `image_picker`, `csv`, `intl`
- **UI & Animations**: `shimmer` (loading placeholders)
- **Web Deployment**: Docker + Nginx (`Dockerfile`, `docker-compose.yml`, `nginx.conf`)

## 🔧 Getting Started

1. **Prerequisites**: Ensure you have the Flutter SDK installed.
2. **Install Dependencies**:
   ```bash
   flutter pub get
   ```
3. **Configure Backend**: Ensure the Manju Medicine FastAPI backend is running. In debug mode, [api_client.dart](lib/services/api_client.dart) targets `http://localhost:8000` (and the production backend URL in release mode).
4. **Run the App**:
   ```bash
   flutter run -d chrome
   ```
