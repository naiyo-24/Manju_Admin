import 'package:flutter/material.dart';
import '../../../themes/app_theme.dart';

class DashboardNavItem {
  final int branchIndex;
  final String label;
  final IconData icon;

  const DashboardNavItem({
    required this.branchIndex,
    required this.label,
    required this.icon,
  });
}

class DashboardNavSection {
  final String title;
  final IconData icon;
  final List<DashboardNavItem> items;

  const DashboardNavSection({
    required this.title,
    required this.icon,
    required this.items,
  });
}

class DashboardThinSidebar extends StatelessWidget {
  final List<DashboardNavSection> sections;
  final int currentIndex;
  final VoidCallback onExpand;
  final ValueChanged<int> onSelectBranch;
  final VoidCallback onCheckUpdates;
  final VoidCallback onLogout;

  const DashboardThinSidebar({
    super.key,
    required this.sections,
    required this.currentIndex,
    required this.onExpand,
    required this.onSelectBranch,
    required this.onCheckUpdates,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      color: AppTheme.backgroundColor,
      child: Column(
        children: [
          const SizedBox(height: 16),
          IconButton(
            icon: const Icon(Icons.menu, color: AppTheme.primaryGreen),
            tooltip: 'Expand Menu',
            onPressed: onExpand,
          ),
          const Divider(height: 24),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final section in sections) ...[
                  for (final item in section.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Tooltip(
                        message: '${section.title}: ${item.label}',
                        child: IconButton(
                          icon: Icon(
                            item.icon,
                            color: currentIndex == item.branchIndex
                                ? AppTheme.primaryGreen
                                : AppTheme.textSecondary,
                          ),
                          onPressed: () => onSelectBranch(item.branchIndex),
                        ),
                      ),
                    ),
                  const Divider(height: 16),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.system_update_alt,
              color: AppTheme.primaryGreen,
            ),
            tooltip: 'Check for Updates',
            onPressed: onCheckUpdates,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: IconButton(
              icon: const Icon(Icons.logout, color: AppTheme.pricePink),
              tooltip: 'Logout',
              onPressed: onLogout,
            ),
          ),
        ],
      ),
    );
  }
}
