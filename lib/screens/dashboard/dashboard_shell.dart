import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../themes/app_theme.dart';

class DashboardShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const DashboardShell({super.key, required this.navigationShell});

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }
    Widget _buildMobileNavBar() {
    final currentIndex = navigationShell.currentIndex;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadowDark.withValues(alpha: 0.4),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _buildMobileNavItem(
                icon: Icons.dashboard,
                label: 'Overview',
                isSelected: currentIndex == 0,
                onTap: () => _goBranch(0),
              ),
              _buildMobileNavItem(
                icon: Icons.health_and_safety,
                label: 'Doctors',
                isSelected: currentIndex == 1,
                onTap: () => _goBranch(1),
              ),
              _buildMobileNavItem(
                icon: Icons.event_available,
                label: 'Appts',
                isSelected: currentIndex == 2,
                onTap: () => _goBranch(2),
              ),
              _buildMobileNavItem(
                icon: Icons.science_outlined,
                label: 'Labs',
                isSelected: currentIndex == 3,
                onTap: () => _goBranch(3),
              ),
              _buildMobileNavItem(
                icon: Icons.biotech,
                label: 'Tests',
                isSelected: currentIndex == 4,
                onTap: () => _goBranch(4),
              ),
              _buildMobileNavItem(
                icon: Icons.format_quote,
                label: 'Reviews',
                isSelected: currentIndex == 5,
                onTap: () => _goBranch(5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final color = isSelected ? AppTheme.primaryGreen : AppTheme.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryGreen.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showExitDialog(BuildContext context) async {
    final shouldPop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Exit App?',
          style: TextStyle(
            color: AppTheme.primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text('Are you sure you want to exit the application?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Exit',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (shouldPop ?? false) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Determine if we should show a sidebar or bottom nav based on screen width
    final isDesktop = MediaQuery.of(context).size.width >= 800;

    Widget scaffoldContent;
    if (isDesktop) {
      scaffoldContent = Scaffold(
        body: Row(
          children: [
            Container(
              color: AppTheme.backgroundColor,
              child: Column(
                children: [
                  Expanded(
                    child: NavigationRail(
                      selectedIndex: navigationShell.currentIndex,
                      onDestinationSelected: _goBranch,
                      labelType: NavigationRailLabelType.all,
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.dashboard),
                          label: Text('Overview'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.health_and_safety),
                          label: Text('Doctors'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.event_available),
                          label: Text('Appointments'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.science_outlined),
                          label: Text('Lab Bookings'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.biotech),
                          label: Text('Lab Tests'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.format_quote),
                          label: Text('Testimonials'),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: IconButton(
                      icon: const Icon(Icons.logout, color: AppTheme.pricePink),
                      tooltip: 'Logout',
                      onPressed: () {
                        ref.read(authProvider.notifier).logout();
                      },
                    ),
                  ),
                ],
              ),
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
        } else {
      scaffoldContent = Scaffold(
        body: navigationShell,
        bottomNavigationBar: _buildMobileNavBar(),
      );
    }

    return Focus(
      autofocus: true,
      canRequestFocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace) {
          // Only trigger if no other focus node has primary focus (like a text field)
          if (FocusManager.instance.primaryFocus == node) {
            if (navigationShell.currentIndex != 0) {
              _goBranch(0);
            } else {
              _showExitDialog(context);
            }
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;

          if (navigationShell.currentIndex != 0) {
            _goBranch(0);
          } else {
            await _showExitDialog(context);
          }
        },
        child: scaffoldContent,
      ),
    );
  }
}
