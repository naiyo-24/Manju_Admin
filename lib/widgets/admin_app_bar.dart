import 'package:flutter/material.dart';
import '../screens/dashboard/dashboard_shell.dart';
import '../themes/app_theme.dart';

/// Shared AppBar used across all admin screens for consistent header styling.
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final IconData? icon;
  final Widget? leadingWidget;
  final List<Widget>? actions;

  const AdminAppBar({
    super.key,
    required this.title,
    this.icon,
    this.leadingWidget,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 800;
    final isCompact = screenWidth < 600;

    return AppBar(
      backgroundColor: AppTheme.backgroundColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      leading: isMobile
          ? IconButton(
              icon: const Icon(Icons.menu, color: AppTheme.primaryGreen),
              tooltip: 'Open Menu',
              onPressed: () =>
                  DashboardShell.mobileScaffoldKey.currentState?.openDrawer(),
            )
          : null,
      titleSpacing: isMobile ? 4 : (isCompact ? 16 : 24),
      foregroundColor: AppTheme.primaryGreen,
      title: Row(
        children: [
          if (leadingWidget != null) ...[
            leadingWidget!,
            const SizedBox(width: 12),
          ] else if (icon != null) ...[
            Icon(icon, color: AppTheme.primaryGreen, size: isCompact ? 22 : 24),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompact ? 18 : 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.primaryGreen,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
      actions: actions != null
          ? [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (screenWidth * 0.55).clamp(48.0, 420.0),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [...actions!, const SizedBox(width: 8)],
                  ),
                ),
              ),
            ]
          : null,
    );
  }
}
