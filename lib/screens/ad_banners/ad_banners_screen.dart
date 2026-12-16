import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/ad_banner.dart';
import '../../providers/ad_banner_provider.dart';
import '../../services/api_client.dart';
import '../../themes/app_theme.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../widgets/client_search_bar.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/neumorphic_card.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../widgets/responsive_split_pane.dart';
import 'widgets/ad_banner_form_dialog.dart';

class AdBannersScreen extends ConsumerStatefulWidget {
  const AdBannersScreen({super.key});

  @override
  ConsumerState<AdBannersScreen> createState() => _AdBannersScreenState();
}

class _AdBannersScreenState extends ConsumerState<AdBannersScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  AdBanner? _editingBanner;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String? _resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  void _openEditForm(AdBanner banner) {
    if (ResponsiveSplitPane.isWide(context)) {
      setState(() => _editingBanner = banner);
    } else {
      showDialog(
        context: context,
        builder: (_) => AdBannerFormDialog(existing: banner),
      );
    }
  }

  void _showPreviewDialog(AdBanner banner) {
    final imageUrl = _resolveImageUrl(banner.imageUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          banner.displayTitle,
          style: const TextStyle(
            color: AppTheme.primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 190,
                  width: double.infinity,
                  child: banner.imageBytes != null
                      ? Image.memory(banner.imageBytes!, fit: BoxFit.cover)
                      : (imageUrl != null
                          ? Image.network(imageUrl, fit: BoxFit.cover)
                          : Container(
                              color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                              child: const Icon(
                                Icons.campaign_outlined,
                                size: 48,
                                color: AppTheme.primaryGreen,
                              ),
                            )),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Status: ${banner.isActive ? 'Active' : 'Inactive'}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: banner.isActive
                      ? AppTheme.primaryGreen
                      : AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Added: ${DateFormat('MMM dd, yyyy • hh:mm a').format(banner.createdAt)}',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, adBannerProvider);
    final bannersAsync = ref.watch(adBannerProvider);

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Ad Banners',
        icon: Icons.campaign_outlined,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => ref.read(adBannerProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const AdBannerFormDialog(),
        ),
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Upload Banner'),
      ),
      body: ResponsiveSplitPane(
        sidePanel: _editingBanner != null
            ? AdBannerFormDialog(
                existing: _editingBanner!,
                embedded: true,
                onClose: () => setState(() => _editingBanner = null),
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
                      title: 'Total Banners',
                      value: bannersAsync.maybeWhen(
                        data: (list) => list.length.toString(),
                        orElse: () => '-',
                      ),
                      icon: Icons.campaign_outlined,
                      iconColor: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AdminStatCard(
                      title: 'Active Banners',
                      value: bannersAsync.maybeWhen(
                        data: (list) =>
                            list.where((b) => b.isActive).length.toString(),
                        orElse: () => '-',
                      ),
                      icon: Icons.visibility,
                      iconColor: Colors.teal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClientSearchBar(
                controller: _searchController,
                query: _searchQuery,
                hintText: 'Search banners by title...',
                onChanged: (v) => setState(() => _searchQuery = v),
                onClear: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
              Expanded(
                child: bannersAsync.when(
                  loading: () => const NeumorphicLoader(count: 4),
                  error: (err, _) => ErrorFallbackView(
                    message: 'Unable to load ad banners.',
                    onRetry: () =>
                        ref.read(adBannerProvider.notifier).refresh(),
                  ),
                  data: (banners) {
                    final query = _searchQuery.trim().toLowerCase();
                    final filtered = query.isEmpty
                        ? banners
                        : banners
                            .where(
                              (b) =>
                                  b.displayTitle.toLowerCase().contains(query),
                            )
                            .toList();

                    if (banners.isEmpty) {
                      return RefreshIndicator(
                        color: AppTheme.primaryGreen,
                        onRefresh: () =>
                            ref.read(adBannerProvider.notifier).refresh(),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 100),
                            Center(
                              child: Text(
                                'No ad banners uploaded yet. Tap "Upload Banner" to add one.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          'No banners found for "$_searchQuery"',
                          style: const TextStyle(color: AppTheme.textSecondary),
                        ),
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 520;

                        return RefreshIndicator(
                          color: AppTheme.primaryGreen,
                          onRefresh: () =>
                              ref.read(adBannerProvider.notifier).refresh(),
                          child: ListView.separated(
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            padding: const EdgeInsets.fromLTRB(4, 8, 4, 88),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final banner = filtered[index];
                              final imageUrl = _resolveImageUrl(banner.imageUrl);

                              final activeSwitch = Switch(
                                value: banner.isActive,
                                activeThumbColor: AppTheme.primaryGreen,
                                onChanged: (_) async {
                                  try {
                                    await ref
                                        .read(adBannerProvider.notifier)
                                        .toggleActive(banner);
                                  } catch (e) {
                                    if (context.mounted) {
                                      showErrorSnackBar(context, e);
                                    }
                                  }
                                },
                              );

                              final editButton = IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppTheme.primaryGreen,
                                ),
                                tooltip: 'Edit Banner',
                                onPressed: () => _openEditForm(banner),
                              );

                              return NeumorphicCard(
                                padding: 14,
                                onTap: () => _showPreviewDialog(banner),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: SizedBox(
                                            width: isCompact ? 84 : 120,
                                            height: isCompact ? 54 : 72,
                                            child: banner.imageBytes != null
                                                ? Image.memory(
                                                    banner.imageBytes!,
                                                    fit: BoxFit.cover,
                                                  )
                                                : (imageUrl != null
                                                    ? Image.network(
                                                        imageUrl,
                                                        fit: BoxFit.cover,
                                                      )
                                                    : Container(
                                                        color: AppTheme
                                                            .primaryGreen
                                                            .withValues(
                                                          alpha: 0.1,
                                                        ),
                                                        child: const Icon(
                                                          Icons
                                                              .campaign_outlined,
                                                          color: AppTheme
                                                              .primaryGreen,
                                                        ),
                                                      )),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                banner.displayTitle,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: isCompact ? 15 : 16,
                                                  color: AppTheme.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: (banner.isActive
                                                          ? AppTheme.primaryGreen
                                                          : AppTheme
                                                              .textSecondary)
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  banner.isActive
                                                      ? 'Active'
                                                      : 'Inactive',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: banner.isActive
                                                        ? AppTheme.primaryGreen
                                                        : AppTheme
                                                            .textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (!isCompact) ...[
                                          const SizedBox(width: 12),
                                          activeSwitch,
                                          editButton,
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
                                          editButton,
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
