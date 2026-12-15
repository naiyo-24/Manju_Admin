import 'package:flutter/material.dart';

import '../themes/app_theme.dart';

/// Shared responsive split-pane container:
/// - On wide/web screens (`>= 850px`), slides [sidePanel] into the right 50%
///   while shrinking [mainContent] to the left 50%.
/// - On mobile/narrow screens, [sidePanel] is omitted (dialogs are used instead).
class ResponsiveSplitPane extends StatelessWidget {
  static const double wideBreakpoint = 850;

  final Widget mainContent;
  final Widget? sidePanel;

  const ResponsiveSplitPane({
    super.key,
    required this.mainContent,
    this.sidePanel,
  });

  static bool isWide(BuildContext context) =>
      MediaQuery.of(context).size.width >= wideBreakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= wideBreakpoint;
        return Row(
          children: [
            Expanded(child: mainContent),
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              child: (wide && sidePanel != null)
                  ? SizedBox(
                      width: constraints.maxWidth * 0.5,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                        child: sidePanel,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }
}

/// Shared neumorphic container for embedded right-hand side edit panels.
class EmbeddedPanelContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const EmbeddedPanelContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadowDark.withValues(alpha: 0.45),
            offset: const Offset(4, 4),
            blurRadius: 16,
          ),
          const BoxShadow(
            color: Colors.white,
            offset: Offset(-4, -4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
