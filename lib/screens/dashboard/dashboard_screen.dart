import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/lab_booking_provider.dart';
import '../../providers/lab_test_provider.dart';
import '../../providers/medicine_order_alert_provider.dart';
import '../../themes/app_theme.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/logout_dialog.dart';
import '../../widgets/medicine_order_bell_button.dart';
import '../../widgets/neumorphic_loader.dart';
import 'widgets/activity_feed.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Widget _buildWsStatusDot(WsConnectionStatus status) {
    final (Color color, String tooltip) = switch (status) {
      WsConnectionStatus.connected => (Colors.green, 'Live (Connected)'),
      WsConnectionStatus.reconnecting => (Colors.amber, 'Reconnecting...'),
      WsConnectionStatus.disconnected => (Colors.red, 'Disconnected'),
    };
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    
    final doctorsAsync = ref.watch(doctorProvider);
    final labBookingsAsync = ref.watch(labBookingProvider);
    final appointmentsAsync = ref.watch(appointmentProvider);
    final labTestsAsync = ref.watch(labTestProvider);
    
    final doctorCount = (ref.read(doctorProvider.notifier).totalCount ??
            doctorsAsync.value?.length ??
            0)
        .toString();
    final labBookingCount = labBookingsAsync.value?.where((b) => b.status.toUpperCase() == 'PENDING_CONFIRMATION').length.toString() ?? '0';
    
    final pendingApptCount = appointmentsAsync.value?.where((a) => a.status.toUpperCase() == 'PENDING_CONFIRMATION').length.toString() ?? '0';
    final isLoading = doctorsAsync.isLoading ||
        labBookingsAsync.isLoading ||
        appointmentsAsync.isLoading ||
        labTestsAsync.isLoading;
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AdminAppBar(
        title: MediaQuery.of(context).size.width < 600
            ? 'Manju Medical'
            : 'Manju Medical Stores & Digital Clinic',
        leadingWidget: Image.asset(
          'assets/manju.png',
          height: 40,
          errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.local_pharmacy),
        ),
        actions: [
          _buildWsStatusDot(
            ref.watch(
              medicineOrderAlertProvider.select((s) => s.connectionStatus),
            ),
          ),
          const MedicineOrderBellButton(),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.primaryGreen),
            tooltip: 'Refresh',
            onPressed: () {
              ref.invalidate(doctorProvider);
              ref.invalidate(appointmentProvider);
              ref.invalidate(labBookingProvider);
              ref.invalidate(labTestProvider);
            },
          ),
          if (MediaQuery.of(context).size.width < 800)
            IconButton(
              icon: const Icon(Icons.logout, color: AppTheme.pricePink),
              tooltip: 'Logout',
              onPressed: () => showLogoutConfirmationDialog(context, ref),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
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
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: AppTheme.defaultScreenPadding.add(
              const EdgeInsets.only(bottom: 24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Premium Greeting Banner
                _buildPremiumBanner(context),
              const SizedBox(height: 32),
              
              // Quick Actions
              Text('Overview', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppTheme.primaryGreen)),
              const SizedBox(height: 16),
              
              // Stats Grid
              isLoading 
                ? const NeumorphicLoader(count: 3, isGrid: true)
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 600;
                      return GridView.count(
                        crossAxisCount: isWide ? 3 : 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: isWide
                            ? (constraints.maxWidth > 900 ? 3.0 : 2.1)
                            : 1.4,
                        children: [
                          AdminStatCard(
                            title: 'Active Doctors', 
                            value: doctorCount, 
                            icon: Icons.health_and_safety, 
                            iconColor: AppTheme.primaryGreen,
                            onTap: () => context.go('/doctors'),
                          ),
                          AdminStatCard(
                            title: 'Pending Appointments', 
                            value: pendingApptCount, 
                            icon: Icons.calendar_today, 
                            iconColor: AppTheme.primaryGreen,
                            onTap: () => context.go('/appointments'),
                          ),
                          AdminStatCard(
                            title: 'Pending Lab Bookings', 
                            value: labBookingCount, 
                            icon: Icons.science_outlined, 
                            iconColor: AppTheme.accentGreen,
                            onTap: () => context.go('/lab-bookings'),
                          ),
                        ],
                      );
                    },
                  ),
              
              const SizedBox(height: 36),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Activity', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () => context.push('/dashboard/activities'),
                    child: const Text(
                      'View All',
                      style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Show only the last 24h activities initially; "View All" opens the full feed.
              if (isLoading)
                const NeumorphicLoader(count: 2)
              else
                ActivityFeedList(
                  activities: buildActivityFeedItems(
                    context: context,
                    doctors: doctorsAsync.value ?? const [],
                    appointments: appointmentsAsync.value ?? const [],
                    labBookings: labBookingsAsync.value ?? const [],
                    labTests: labTestsAsync.value ?? const [],
                    last24HoursOnly: true,
                  ),
                  emptyMessage: 'No activity in the last 24 hours.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning, Admin! ☀️';
    } else if (hour < 17) {
      return 'Good Afternoon, Admin! 🌤️';
    } else {
      return 'Good Evening, Admin! 🌙';
    }
  }

  Widget _buildPremiumBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.promoGradientStart, AppTheme.promoGradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.promoGradientEnd.withValues(alpha: 0.4),
            offset: const Offset(0, 10),
            blurRadius: 20,
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Background decorative elements
          Positioned(
            right: -40,
            top: -40,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -50,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
          ),
          // Content
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getGreeting(),
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -0.5),
              ),
              const SizedBox(height: 8),
              Text(
                'Your medical ecosystem is running smoothly.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ],
      ),
    );
  }
}
