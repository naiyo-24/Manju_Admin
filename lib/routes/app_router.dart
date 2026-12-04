import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/appointments/appointments_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/common/section_placeholder_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/dashboard/dashboard_shell.dart';
import '../screens/doctors/doctor_bookings_screen.dart';
import '../screens/lab_bookings/lab_bookings_screen.dart';
import '../screens/lab_tests/lab_tests_screen.dart';
import '../screens/testimonials/testimonials_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/dashboard',
    redirect: (context, state) {
      final isLoggingIn = state.matchedLocation == '/login';

      if (!authState && !isLoggingIn) return '/login';
      if (authState && isLoggingIn) return '/dashboard';

      return null;
    },
    routes: [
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
                builder: (context, state) => const SectionPlaceholderScreen(
                  sectionName: 'Outdoor Screen',
                  title: 'Department',
                  icon: Icons.apartment,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/outdoor/doctors',
                builder: (context, state) => const SectionPlaceholderScreen(
                  sectionName: 'Outdoor Screen',
                  title: 'Doctors',
                  icon: Icons.health_and_safety,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/outdoor/lab-tests',
                builder: (context, state) => const SectionPlaceholderScreen(
                  sectionName: 'Outdoor Screen',
                  title: 'Lab Tests',
                  icon: Icons.biotech,
                ),
              ),
            ],
          ),
          // 9-11: Waiting Screen
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/waiting/departments',
                builder: (context, state) => const SectionPlaceholderScreen(
                  sectionName: 'Waiting Screen',
                  title: 'Department',
                  icon: Icons.apartment,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/waiting/doctors',
                builder: (context, state) => const SectionPlaceholderScreen(
                  sectionName: 'Waiting Screen',
                  title: 'Doctors',
                  icon: Icons.health_and_safety,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/waiting/lab-tests',
                builder: (context, state) => const SectionPlaceholderScreen(
                  sectionName: 'Waiting Screen',
                  title: 'Lab Tests',
                  icon: Icons.biotech,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
