import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../widgets/admin_app_bar.dart';
import '../../../widgets/admin_stat_card.dart';
import '../../../widgets/client_search_bar.dart';
import '../../../widgets/neumorphic_card.dart';
import '../../../widgets/neumorphic_loader.dart';
import '../../../widgets/responsive_split_pane.dart';
import 'widgets/outdoor_lab_test_form_dialog.dart';
import 'widgets/outdoor_media_widgets.dart';

class OutdoorLabTestsScreen extends ConsumerStatefulWidget {
  final DisplayScope scope;

  const OutdoorLabTestsScreen({
    super.key,
    this.scope = DisplayScope.outdoor,
  });

  @override
  ConsumerState<OutdoorLabTestsScreen> createState() =>
      _OutdoorLabTestsScreenState();
}

class _OutdoorLabTestsScreenState extends ConsumerState<OutdoorLabTestsScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  OutdoorLabTest? _editingTest;

  DisplayScope get scope => widget.scope;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 250) {
      final notifier = ref.read(outdoorLabTestProvider(scope).notifier);
      if (notifier.hasMore && !notifier.isLoadingMore) {
        setState(() {});
        notifier.loadMore().then((_) {
          if (mounted) setState(() {});
        });
      }
    }
  }

  void _openEditForm(OutdoorLabTest test) {
    if (ResponsiveSplitPane.isWide(context)) {
      setState(() => _editingTest = test);
    } else {
      showDialog(
        context: context,
        builder: (_) => OutdoorLabTestFormDialog(
          existing: test,
          scope: scope,
        ),
      );
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref.read(outdoorLabTestProvider(scope).notifier).searchLabTests(value);
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _searchQuery = '');
    ref.read(outdoorLabTestProvider(scope).notifier).searchLabTests('');
  }

  void _showDetails(
    BuildContext context,
    OutdoorLabTest test,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          test.nameEn.isNotEmpty ? test.nameEn : test.name,
          style: const TextStyle(
            color: AppTheme.primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (test.imageUrl != null || test.videoUrl != null) ...[
                OutdoorMediaPreview(
                  imageUrl: test.imageUrl,
                  videoUrl: test.videoUrl,
                  fallbackIcon: Icons.biotech,
                  size: 64,
                ),
                const SizedBox(height: 12),
              ],
              Text('Bengali Name: ${test.name}'),
              if (test.description != null && test.description!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Bengali Desc: ${test.description}'),
                ),
              const Divider(height: 20),
              Text('English Name: ${test.nameEn}'),
              if (test.descriptionEn != null && test.descriptionEn!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('English Desc: ${test.descriptionEn}'),
                ),
              const Divider(height: 20),
              Text(
                'Screen: ${scope.screenTitle} • Active: ${test.isActive ? "Yes" : "No"} • Order: ${test.sortOrder}',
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
    listenForAsyncError(context, ref, outdoorLabTestProvider(scope));
    final testsAsync = ref.watch(outdoorLabTestProvider(scope));

    return Scaffold(
      appBar: AdminAppBar(
        title: '${scope.screenTitle} • Lab Tests',
        icon: Icons.biotech,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(outdoorLabTestProvider(scope).notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => showDialog(
          context: context,
          builder: (_) => OutdoorLabTestFormDialog(scope: scope),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Lab Test'),
      ),
      body: ResponsiveSplitPane(
        sidePanel: _editingTest != null
            ? OutdoorLabTestFormDialog(
                existing: _editingTest!,
                scope: scope,
                embedded: true,
                onClose: () => setState(() => _editingTest = null),
              )
            : null,
        mainContent: Column(
          children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: AdminStatCard(
                    title: 'Total Lab Tests',
                    value: testsAsync.maybeWhen(
                      data: (list) => list.length.toString(),
                      orElse: () => '-',
                    ),
                    icon: Icons.biotech,
                    iconColor: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Active',
                    value: testsAsync.maybeWhen(
                      data: (list) =>
                          list.where((t) => t.isActive).length.toString(),
                      orElse: () => '-',
                    ),
                    icon: Icons.visibility,
                    iconColor: AppTheme.accentGreen,
                  ),
                ),
              ],
            ),
          ),
          ClientSearchBar(
            controller: _searchController,
            query: _searchQuery,
            hintText: 'Search lab tests...',
            onChanged: _onSearchChanged,
            onClear: _clearSearch,
          ),
          Expanded(
            child: testsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: NeumorphicLoader(count: 4),
              ),
              error: (err, _) => ErrorFallbackView(
                message:
                    'Unable to load ${scope.screenTitle.toLowerCase()} lab tests.',
                onRetry: () =>
                    ref.read(outdoorLabTestProvider(scope).notifier).refresh(),
              ),
              data: (tests) {
                final filteredTests = tests;

                if (filteredTests.isEmpty) {
                  if (_searchQuery.trim().isNotEmpty) {
                    return Center(
                      child: Text(
                        'No lab tests found for "$_searchQuery"',
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                    );
                  }
                  return Center(
                    child: Text(
                      'No ${scope.screenTitle.toLowerCase()} lab tests added yet.',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isCompact = constraints.maxWidth < 500;
                    final notifier =
                        ref.read(outdoorLabTestProvider(scope).notifier);
                    final showLoadMore = notifier.hasMore;

                    return RefreshIndicator(
                      color: AppTheme.primaryGreen,
                      onRefresh: () => ref
                          .read(outdoorLabTestProvider(scope).notifier)
                          .refresh(),
                      child: ListView.separated(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: filteredTests.length + (showLoadMore ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        if (index == filteredTests.length) {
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
                        final test = filteredTests[index];

                        return NeumorphicCard(
                          padding: isCompact ? 12 : 16,
                          onTap: () => _showDetails(context, test),
                          child: Row(
                            children: [
                              OutdoorMediaPreview(
                                imageUrl: test.imageUrl,
                                videoUrl: test.videoUrl,
                                fallbackIcon: Icons.biotech,
                                size: isCompact ? 42 : 48,
                              ),
                              SizedBox(width: isCompact ? 12 : 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${test.nameEn} (${test.name})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: isCompact ? 14 : 16,
                                        color: AppTheme.primaryGreen,
                                      ),
                                    ),
                                    if (test.descriptionEn != null &&
                                        test.descriptionEn!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        test.descriptionEn!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: isCompact ? 12 : 13,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppTheme.accentGreen,
                                ),
                                tooltip: 'Edit Lab Test',
                                onPressed: () => _openEditForm(test),
                              ),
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
    );
  }
}
