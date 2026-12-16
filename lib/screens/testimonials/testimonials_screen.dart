import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/testimonial.dart';
import '../../providers/testimonial_provider.dart';
import '../../services/api_client.dart';
import '../../themes/app_theme.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/neumorphic_card.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../widgets/responsive_split_pane.dart';
import 'widgets/testimonial_form_dialog.dart';

class TestimonialsScreen extends ConsumerStatefulWidget {
  const TestimonialsScreen({super.key});

  @override
  ConsumerState<TestimonialsScreen> createState() => _TestimonialsScreenState();
}

class _TestimonialsScreenState extends ConsumerState<TestimonialsScreen> {
  final ScrollController _scrollController = ScrollController();
  Testimonial? _editingTestimonial;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 250) {
      final notifier = ref.read(testimonialProvider.notifier);
      if (notifier.hasMore && !notifier.isLoadingMore) {
        setState(() {});
        notifier.loadMore().then((_) {
          if (mounted) setState(() {});
        });
      }
    }
  }

  void _openEditForm(Testimonial item) {
    if (ResponsiveSplitPane.isWide(context)) {
      setState(() => _editingTestimonial = item);
    } else {
      showDialog(
        context: context,
        builder: (_) => TestimonialFormDialog(existing: item),
      );
    }
  }

  String? _resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, testimonialProvider);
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
      body: ResponsiveSplitPane(
        sidePanel: _editingTestimonial != null
            ? TestimonialFormDialog(
                existing: _editingTestimonial!,
                embedded: true,
                onClose: () => setState(() => _editingTestimonial = null),
              )
            : null,
        mainContent: Padding(
          padding: AppTheme.defaultScreenPadding,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Testimonials',
                    value: ref.read(testimonialProvider.notifier).totalCount
                            ?.toString() ??
                        testimonialsAsync.maybeWhen(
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
                    value: ref.read(testimonialProvider.notifier).activeCount
                            ?.toString() ??
                        testimonialsAsync.maybeWhen(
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
                error: (err, _) => ErrorFallbackView(
                  message: 'Unable to load testimonials.',
                  onRetry: () =>
                      ref.read(testimonialProvider.notifier).loadTestimonials(),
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
                      final notifier = ref.read(testimonialProvider.notifier);
                      final showLoadMore = notifier.hasMore;

                      return RefreshIndicator(
                        color: AppTheme.primaryGreen,
                        onRefresh: () => ref
                            .read(testimonialProvider.notifier)
                            .loadTestimonials(),
                        child: ListView.separated(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                        itemCount: testimonials.length + (showLoadMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index == testimonials.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: notifier.isLoadingMore
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppTheme.primaryGreen,
                                        ),
                                      )
                                    : const Text(
                                        'Scroll to load more...',
                                        style: TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                              ),
                            );
                          }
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

                          final actionIcons = IconButton(
                            icon: const Icon(
                              Icons.edit,
                              color: AppTheme.primaryGreen,
                            ),
                            tooltip: 'Edit',
                            onPressed: () => _openEditForm(item),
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
                      ),
                    );
                  },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}