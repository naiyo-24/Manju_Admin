import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/outdoor_models.dart';
import '../providers/auth_provider.dart';
import '../screens/ad_banners/ad_banners_screen.dart';
import '../screens/appointments/appointments_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/dashboard/dashboard_shell.dart';
import '../screens/dashboard/recent_activity_screen.dart';
import '../screens/doctor_departments/doctor_departments_screen.dart';
import '../screens/doctor_in_chamber/doctor_in_chamber_screen.dart';
import '../screens/doctors/doctor_bookings_screen.dart';
import '../screens/lab_bookings/lab_bookings_screen.dart';
import '../screens/lab_tests/lab_tests_screen.dart';
import '../screens/medicine_orders/medicine_orders_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/outdoor/outdoor_categories_screen.dart';
import '../screens/outdoor/outdoor_doctors_screen.dart';
import '../screens/outdoor/outdoor_lab_tests_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/testimonials/testimonials_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Use a refreshListenable instead of ref.watch(authProvider) so GoRouter is
  // created only once at app startup and does not reset to `/splash` on login/logout.
  final authListenable = ValueNotifier<bool>(ref.read(authProvider));
  ref.listen<bool>(authProvider, (_, next) {
    authListenable.value = next;
  });
  ref.onDispose(authListenable.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: authListenable,
    redirect: (context, state) {
      final isSplashing = state.matchedLocation == '/splash';
      if (isSplashing) return null;

      final isLoggedIn = ref.read(authProvider);
      final isLoggingIn = state.matchedLocation == '/login';

      if (!isLoggedIn && !isLoggingIn) return '/login';
      if (isLoggedIn && isLoggingIn) return '/dashboard';

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return DashboardShell(navigationShell: navigationShell);
        },
        branches: [
          // 0-5: Application
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
                routes: [
                  GoRoute(
                    path: 'activities',
                    builder: (context, state) => const RecentActivityScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/doctors',
                builder: (context, state) => const DoctorBookingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/appointments',
                builder: (context, state) => const AppointmentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/lab-bookings',
                builder: (context, state) => const LabBookingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/lab_tests',
                builder: (context, state) => const LabTestsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/testimonials',
                builder: (context, state) => const TestimonialsScreen(),
              ),
            ],
          ),
          // 6-8: Outdoor Screen
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/outdoor/departments',
                builder: (context, state) => const OutdoorCategoriesScreen(
                  scope: DisplayScope.outdoor,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/outdoor/doctors',
                builder: (context, state) => const OutdoorDoctorsScreen(
                  scope: DisplayScope.outdoor,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/outdoor/lab-tests',
                builder: (context, state) => const OutdoorLabTestsScreen(
                  scope: DisplayScope.outdoor,
                ),
              ),
            ],
          ),
          // 9-11: Indoor Screen
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/indoor/departments',
                builder: (context, state) => const OutdoorCategoriesScreen(
                  scope: DisplayScope.indoor,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/indoor/doctors',
                builder: (context, state) => const OutdoorDoctorsScreen(
                  scope: DisplayScope.indoor,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/indoor/lab-tests',
                builder: (context, state) => const OutdoorLabTestsScreen(
                  scope: DisplayScope.indoor,
                ),
              ),
            ],
          ),
          // 12: Medicine Orders (shown under Application section in sidebar)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/medicine-orders',
                builder: (context, state) => const MedicineOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notifications',
                builder: (context, state) => const NotificationsScreen(),
              ),
            ],
          ),
          // 14: Ad Banners (shown under Application section in sidebar)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/ad-banners',
                builder: (context, state) => const AdBannersScreen(),
              ),
            ],
          ),
          // 15: Dr. Department (shown under Application section in sidebar)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/doctor-departments',
                builder: (context, state) => const DoctorDepartmentsScreen(),
              ),
            ],
          ),
          // 16: Dr. in Chamber (shown under Application section in sidebar)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/doctors-in-chamber',
                builder: (context, state) => const DoctorInChamberScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
