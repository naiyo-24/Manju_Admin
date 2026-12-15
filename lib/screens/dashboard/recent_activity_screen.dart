import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/appointment_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/lab_booking_provider.dart';
import '../../providers/lab_test_provider.dart';
import '../../themes/app_theme.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/neumorphic_loader.dart';
import 'widgets/activity_feed.dart';

class RecentActivityScreen extends ConsumerWidget {
  const RecentActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doctorsAsync = ref.watch(doctorProvider);
    final labBookingsAsync = ref.watch(labBookingProvider);
    final appointmentsAsync = ref.watch(appointmentProvider);
    final labTestsAsync = ref.watch(labTestProvider);

    final isLoading = doctorsAsync.isLoading ||
        labBookingsAsync.isLoading ||
        appointmentsAsync.isLoading ||
        labTestsAsync.isLoading;

    final activities = buildActivityFeedItems(
      context: context,
      doctors: doctorsAsync.value ?? const [],
      appointments: appointmentsAsync.value ?? const [],
      labBookings: labBookingsAsync.value ?? const [],
      labTests: labTestsAsync.value ?? const [],
      last24HoursOnly: false,
    );

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: const AdminAppBar(
        title: 'All Recent Activity',
        icon: Icons.history,
      ),
      body: Padding(
        padding: AppTheme.defaultScreenPadding,
        child: isLoading
            ? const NeumorphicLoader(count: 4)
            : RefreshIndicator(
                color: AppTheme.primaryGreen,
                onRefresh: () async {
                  await Future.wait([
                    ref
                        .refresh(doctorProvider.future)
                        .then<void>((_) {}, onError: (_) {}),
                    ref
                        .refresh(appointmentProvider.future)
                        .then<void>((_) {}, onError: (_) {}),
                    ref
                        .refresh(labBookingProvider.future)
                        .then<void>((_) {}, onError: (_) {}),
                    ref
                        .refresh(labTestProvider.future)
                        .then<void>((_) {}, onError: (_) {}),
                  ]);
                },
                child: ActivityFeedList(
                  activities: activities,
                  shrinkWrap: false,
                  emptyMessage: 'No activity recorded yet.',
                ),
              ),
      ),
    );
  }
}
