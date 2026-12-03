import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/testimonial.dart';
import '../../providers/testimonial_provider.dart';
import '../../services/api_client.dart';
import '../../themes/app_theme.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/neumorphic_card.dart';
import '../../widgets/neumorphic_loader.dart';
import 'widgets/testimonial_form_dialog.dart';

class TestimonialsScreen extends ConsumerWidget {
  const TestimonialsScreen({super.key});

  String? _resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Testimonial item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: const Text('Delete Testimonial?'),
        content: Text('Delete testimonial from "${item.authorName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.pricePink,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(testimonialProvider.notifier).deleteTestimonial(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Testimonial deleted')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting testimonial: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final testimonialsAsync = ref.watch(testimonialProvider);

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Testimonials',
        icon: Icons.format_quote,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(testimonialProvider.notifier).loadTestimonials(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const TestimonialFormDialog(),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Testimonial'),
      ),
      body: Padding(
        padding: AppTheme.defaultScreenPadding,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Testimonials',
                    value: testimonialsAsync.maybeWhen(
                      data: (list) => list.length.toString(),
                      orElse: () => '-',
                    ),
                    icon: Icons.format_quote,
                    iconColor: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Active',
                    value: testimonialsAsync.maybeWhen(
                      data: (list) =>
                          list.where((t) => t.isActive).length.toString(),
                      orElse: () => '-',
                    ),
                    icon: Icons.visibility,
                    iconColor: Colors.teal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: testimonialsAsync.when(
                loading: () => const NeumorphicLoader(count: 4),
                error: (err, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Failed to load testimonials: $err'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => ref
                            .read(testimonialProvider.notifier)
                            .loadTestimonials(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (testimonials) {
                  if (testimonials.isEmpty) {
                    return const Center(
                      child: Text(
                        'No testimonials yet. Tap "Add Testimonial" to create one.',
                      ),
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 500;

                      return ListView.separated(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                        itemCount: testimonials.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = testimonials[index];
                          final imageUrl = _resolveImageUrl(item.imageUrl);

                          final activeSwitch = Switch(
                            value: item.isActive,
                            activeThumbColor: AppTheme.primaryGreen,
                            onChanged: (_) async {
                              try {
                                await ref
                                    .read(testimonialProvider.notifier)
                                    .toggleActive(item);
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Update failed: $e'),
                                    ),
                                  );
                                }
                              }
                            },
                          );

                          final actionIcons = Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppTheme.primaryGreen,
                                ),
                                tooltip: 'Edit',
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (_) => TestimonialFormDialog(
                                      existing: item,
                                    ),
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppTheme.pricePink,
                                ),
                                tooltip: 'Delete',
                                onPressed: () =>
                                    _confirmDelete(context, ref, item),
                              ),
                            ],
                          );

                          return NeumorphicCard(
                            padding: isCompact ? 12 : 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: isCompact ? 22 : 26,
                                      backgroundColor: AppTheme.primaryGreen
                                          .withValues(alpha: 0.1),
                                      backgroundImage: imageUrl != null
                                          ? NetworkImage(imageUrl)
                                          : null,
                                      child: imageUrl == null
                                          ? Text(
                                              item.authorName.isNotEmpty
                                                  ? item.authorName[0]
                                                      .toUpperCase()
                                                  : '?',
                                              style: const TextStyle(
                                                color: AppTheme.primaryGreen,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            )
                                          : null,
                                    ),
                                    SizedBox(width: isCompact ? 12 : 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            spacing: 8,
                                            runSpacing: 2,
                                            children: [
                                              Text(
                                                item.authorName,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: isCompact ? 15 : 16,
                                                  color: AppTheme.textPrimary,
                                                ),
                                              ),
                                              if (item.roleOrTitle != null &&
                                                  item.roleOrTitle!.isNotEmpty)
                                                Text(
                                                  '• ${item.roleOrTitle}',
                                                  style: TextStyle(
                                                    color:
                                                        AppTheme.textSecondary,
                                                    fontSize:
                                                        isCompact ? 12 : 13,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: List.generate(
                                              5,
                                              (i) => Icon(
                                                i < item.rating
                                                    ? Icons.star
                                                    : Icons.star_border,
                                                size: 16,
                                                color: Colors.amber,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            item.message,
                                            style: TextStyle(
                                              fontSize: isCompact ? 13 : 14,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!isCompact) ...[
                                      const SizedBox(width: 12),
                                      Column(
                                        children: [
                                          activeSwitch,
                                          actionIcons,
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                                if (isCompact) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      activeSwitch,
                                      actionIcons,
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}