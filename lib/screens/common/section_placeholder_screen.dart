import 'package:flutter/material.dart';
import '../../themes/app_theme.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/neumorphic_card.dart';

/// Placeholder screen for Outdoor Screen and Waiting Screen sections.
class SectionPlaceholderScreen extends StatelessWidget {
  final String sectionName;
  final String title;
  final IconData icon;

  const SectionPlaceholderScreen({
    super.key,
    required this.sectionName,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AdminAppBar(
        title: '$sectionName • $title',
        icon: icon,
      ),
      body: Padding(
        padding: AppTheme.defaultScreenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: NeumorphicCard(
              padding: 28,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 40,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '$sectionName — $title',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This screen is ready to be configured.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
