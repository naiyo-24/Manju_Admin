import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/medicine_order_alert_provider.dart';
import '../../themes/app_theme.dart';
import '../../widgets/logout_dialog.dart';
import '../../widgets/update_dialog.dart';
import 'widgets/dashboard_sidebar.dart';

class _NavItem {
  final int branchIndex;
  final String label;
  final IconData icon;

  const _NavItem({
    required this.branchIndex,
    required this.label,
    required this.icon,
  });
}

class _NavSection {
  final String title;
  final IconData icon;
  final List<_NavItem> items;

  const _NavSection({
    required this.title,
    required this.icon,
    required this.items,
  });
}

class DashboardShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  /// Key attached to the mobile Scaffold so AdminAppBar can open the drawer.
  static final GlobalKey<ScaffoldState> mobileScaffoldKey =
      GlobalKey<ScaffoldState>();

  const DashboardShell({super.key, required this.navigationShell});

  @override
  ConsumerState<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends ConsumerState<DashboardShell> {
  bool _isDesktopDrawerOpen = true;

  static const List<_NavSection> _sections = [
    _NavSection(
      title: 'Application',
      icon: Icons.apps,
      items: [
        _NavItem(branchIndex: 0, label: 'Overview', icon: Icons.dashboard),
        _NavItem(
          branchIndex: 15,
          label: 'Dr. Department',
          icon: Icons.medical_services_outlined,
        ),
        _NavItem(
          branchIndex: 1,
          label: 'Doctors',
          icon: Icons.health_and_safety,
        ),
        _NavItem(
          branchIndex: 16,
          label: 'Dr. in Chamber',
          icon: Icons.meeting_room_outlined,
        ),
        _NavItem(
          branchIndex: 2,
          label: 'User Appointments',
          icon: Icons.event_available,
        ),
        _NavItem(
          branchIndex: 3,
          label: 'User Lab Bookings',
          icon: Icons.science_outlined,
        ),
        _NavItem(
          branchIndex: 12,
          label: 'User Medicine Orders',
          icon: Icons.medication_outlined,
        ),
        _NavItem(branchIndex: 4, label: 'Lab Tests', icon: Icons.biotech),
        _NavItem(
          branchIndex: 5,
          label: 'Testimonials',
          icon: Icons.format_quote,
        ),
        _NavItem(
          branchIndex: 14,
          label: 'Ad Banners',
          icon: Icons.campaign_outlined,
        ),
      ],
    ),
    _NavSection(
      title: 'Outdoor Screen Management',
      icon: Icons.tv,
      items: [
        _NavItem(branchIndex: 6, label: 'Department', icon: Icons.apartment),
        _NavItem(
          branchIndex: 7,
          label: 'Doctors',
          icon: Icons.health_and_safety,
        ),
        _NavItem(branchIndex: 8, label: 'Lab Tests', icon: Icons.biotech),
      ],
    ),
    _NavSection(
      title: 'Indoor Screen Management',
      icon: Icons.meeting_room,
      items: [
        _NavItem(branchIndex: 9, label: 'Department', icon: Icons.apartment),
        _NavItem(
          branchIndex: 10,
          label: 'Doctors',
          icon: Icons.health_and_safety,
        ),
        _NavItem(branchIndex: 11, label: 'Lab Tests', icon: Icons.biotech),
      ],
    ),
  ];

  void _goBranch(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  void _onSelectItem(int branchIndex, {required bool isMobile}) {
    _goBranch(branchIndex);
    if (isMobile) {
      Navigator.of(context).pop();
    } else {
      setState(() => _isDesktopDrawerOpen = false);
    }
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

  Widget _buildExpandedDrawerContent({required bool isMobile}) {
    final currentIndex = widget.navigationShell.currentIndex;

    return Material(
      color: AppTheme.backgroundColor,
      child: SizedBox(
        width: 260,
        child: Column(
        children: [
          // Header with Logo + Collapse/Close button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(
              children: [
                Image.asset(
                  'assets/manju.png',
                  height: 32,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.local_pharmacy,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Manju Admin',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isMobile ? Icons.close : Icons.menu_open,
                    color: AppTheme.primaryGreen,
                  ),
                  tooltip: isMobile ? 'Close Menu' : 'Collapse Drawer',
                  onPressed: () {
                    if (isMobile) {
                      Navigator.of(context).pop();
                    } else {
                      setState(() => _isDesktopDrawerOpen = false);
                    }
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // 3 Dropdown Sections
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              children: _sections.map((section) {
                final hasActiveChild = section.items.any(
                  (item) => item.branchIndex == currentIndex,
                );

                return Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded:
                        hasActiveChild || section.title == 'Application',
                    leading: Icon(
                      section.icon,
                      color: hasActiveChild
                          ? AppTheme.primaryGreen
                          : AppTheme.textSecondary,
                      size: 20,
                    ),
                    title: Text(
                      section.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: hasActiveChild
                            ? AppTheme.primaryGreen
                            : AppTheme.textPrimary,
                      ),
                    ),
                    iconColor: AppTheme.primaryGreen,
                    collapsedIconColor: AppTheme.textSecondary,
                    tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                    childrenPadding: const EdgeInsets.only(left: 12, bottom: 4),
                    children: section.items.map((item) {
                      final isSelected = item.branchIndex == currentIndex;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          selected: isSelected,
                          selectedTileColor: AppTheme.primaryGreen.withValues(
                            alpha: 0.12,
                          ),
                          leading: Icon(
                            item.icon,
                            size: 19,
                            color: isSelected
                                ? AppTheme.primaryGreen
                                : AppTheme.textSecondary,
                          ),
                          title: Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppTheme.primaryGreen
                                  : AppTheme.textPrimary,
                            ),
                          ),
                          onTap: () =>
                              _onSelectItem(item.branchIndex, isMobile: isMobile),
                        ),
                      );
                    }).toList(),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          // Check for Updates
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: ListTile(
              dense: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: const Icon(Icons.system_update_alt, color: AppTheme.primaryGreen),
              title: const Text(
                'Check for Updates',
                style: TextStyle(
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => checkAndPromptUpdate(context),
            ),
          ),
          // Logout
          Padding(
            padding: const EdgeInsets.all(12),
            child: ListTile(
              dense: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: const Icon(Icons.logout, color: AppTheme.pricePink),
              title: const Text(
                'Logout',
                style: TextStyle(
                  color: AppTheme.pricePink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => showLogoutConfirmationDialog(context, ref),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildThinIconSidebar() {
    final currentIndex = widget.navigationShell.currentIndex;

    return Container(
      width: 68,
      color: AppTheme.backgroundColor,
      child: Column(
        children: [
          const SizedBox(height: 12),
          IconButton(
            icon: const Icon(Icons.menu, color: AppTheme.primaryGreen),
            tooltip: 'Open Drawer',
            onPressed: () => setState(() => _isDesktopDrawerOpen = true),
          ),
          const Divider(height: 16),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              children: [
                for (int s = 0; s < _sections.length; s++) ...[
                  if (s > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      child: Divider(height: 1),
                    ),
                  for (final item in _sections[s].items)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      child: Tooltip(
                        message: '${_sections[s].title} • ${item.label}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              _onSelectItem(item.branchIndex, isMobile: false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: item.branchIndex == currentIndex
                                  ? AppTheme.primaryGreen.withValues(
                                      alpha: 0.14,
                                    )
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              item.icon,
                              size: 21,
                              color: item.branchIndex == currentIndex
                                  ? AppTheme.primaryGreen
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: IconButton(
              icon: const Icon(Icons.system_update_alt, color: AppTheme.primaryGreen),
              tooltip: 'Check for Updates',
              onPressed: () => checkAndPromptUpdate(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: IconButton(
              icon: const Icon(Icons.logout, color: AppTheme.pricePink),
              tooltip: 'Logout',
              onPressed: () => showLogoutConfirmationDialog(context, ref),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(medicineOrderAlertProvider);
    final isDesktop = MediaQuery.of(context).size.width >= 800;

    final Widget scaffoldContent = isDesktop
        ? Scaffold(
            body: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _isDesktopDrawerOpen
                      ? KeyedSubtree(
                          key: const ValueKey('expanded_drawer'),
                          child: _buildExpandedDrawerContent(isMobile: false),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('thin_sidebar'),
                          child: DashboardThinSidebar(
                            sections: _sections
                                .map(
                                  (s) => DashboardNavSection(
                                    title: s.title,
                                    icon: s.icon,
                                    items: s.items
                                        .map(
                                          (i) => DashboardNavItem(
                                            branchIndex: i.branchIndex,
                                            label: i.label,
                                            icon: i.icon,
                                          ),
                                        )
                                        .toList(),
                                  ),
                                )
                                .toList(),
                            currentIndex: widget.navigationShell.currentIndex,
                            onExpand: () =>
                                setState(() => _isDesktopDrawerOpen = true),
                            onSelectBranch: (idx) =>
                                _onSelectItem(idx, isMobile: false),
                            onCheckUpdates: () =>
                                checkAndPromptUpdate(context),
                            onLogout: () =>
                                showLogoutConfirmationDialog(context, ref),
                          ),
                        ),
                ),
                const VerticalDivider(thickness: 1, width: 1),
                Expanded(child: widget.navigationShell),
              ],
            ),
          )
        : Scaffold(
            key: DashboardShell.mobileScaffoldKey,
            drawer: Drawer(
              backgroundColor: AppTheme.backgroundColor,
              child: SafeArea(
                child: _buildExpandedDrawerContent(isMobile: true),
              ),
            ),
            body: widget.navigationShell,
          );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // Close the mobile drawer first if it is currently open.
        if (DashboardShell.mobileScaffoldKey.currentState?.isDrawerOpen ??
            false) {
          DashboardShell.mobileScaffoldKey.currentState?.closeDrawer();
          return;
        }

        // Navigate back to Overview (branch 0) before prompting to exit.
        if (widget.navigationShell.currentIndex != 0) {
          _goBranch(0);
        } else {
          _showExitDialog(context);
        }
      },
      child: Focus(
        autofocus: true,
        canRequestFocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.backspace) {
            if (FocusManager.instance.primaryFocus == node) {
              if (widget.navigationShell.currentIndex != 0) {
                _goBranch(0);
              } else {
                _showExitDialog(context);
              }
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: scaffoldContent,
      ),
    );
  }
}
