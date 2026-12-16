import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import '../../themes/app_theme.dart';
import '../../widgets/error_feedback.dart';
import '../../widgets/admin_app_bar.dart';
import '../../widgets/admin_stat_card.dart';
import '../../models/lab_test.dart';
import '../../providers/lab_test_provider.dart';
import 'widgets/add_lab_test_dialog.dart';
import '../../widgets/neumorphic_card.dart';
import '../../widgets/neumorphic_loader.dart';
import '../../widgets/responsive_split_pane.dart';

class LabTestsScreen extends ConsumerStatefulWidget {
  const LabTestsScreen({super.key});

  @override
  ConsumerState<LabTestsScreen> createState() => _LabTestsScreenState();
}

class _LabTestsScreenState extends ConsumerState<LabTestsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  LabTest? _editingTest;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 250) {
      final notifier = ref.read(labTestProvider.notifier);
      if (notifier.hasMore && !notifier.isLoadingMore) {
        setState(() {});
        notifier.loadMore().then((_) {
          if (mounted) setState(() {});
        });
      }
    }
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref.read(labTestProvider.notifier).searchLabTests(value);
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _searchQuery = '');
    ref.read(labTestProvider.notifier).searchLabTests('');
  }

  void _showAddTestDialog(BuildContext context, bool isPackage) {
    showDialog(
      context: context,
      builder: (context) => AddLabTestDialog(isPackage: isPackage),
    );
  }

  Future<void> _handleBulkImport(BuildContext context) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result.isNotEmpty) {
        final bytes = await result.first.readAsBytes();
        if (bytes.isEmpty) {
          if (context.mounted) {
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to read file')));
          }
          return;
        }

        final csvString = utf8.decode(bytes);
        final List<List<dynamic>> csvTable = Csv().decode(csvString);

        if (csvTable.isEmpty || csvTable.length == 1) {
          if (context.mounted) {
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('CSV file is empty or missing data')));
          }
          return;
        }

        int addedCount = 0;
        final notifier = ref.read(labTestProvider.notifier);

        for (int i = 1; i < csvTable.length; i++) {
          final row = csvTable[i];
          if (row.length >= 3) {
            final title = row[0].toString();
            final price = double.tryParse(row[1].toString()) ?? 0.0;
            final turnaround = row[2].toString();
            final type = row.length > 3 ? row[3].toString().toUpperCase() : 'SINGLE_TEST';
            
            List<String> includes = [];
            if (row.length > 4 && row[4].toString().isNotEmpty) {
               includes = row[4].toString().split(';').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
            }

            final test = LabTest(
              id: '',
              type: type == 'PACKAGE' ? 'PACKAGE' : 'SINGLE_TEST',
              title: title,
              price: price,
              turnaroundTime: turnaround,
              includes: includes,
            );
            
            await notifier.addLabTest(test);
            addedCount++;
          }
        }

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Successfully imported $addedCount lab tests')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error importing CSV: $e')),
        );
      }
    }
  }

  void _showActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.science, color: AppTheme.primaryGreen),
                title: const Text('Add Single Test', style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  _showAddTestDialog(context, false);
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.medical_services, color: AppTheme.accentGreen),
                title: const Text('Add Test Package', style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  _showAddTestDialog(context, true);
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.upload_file, color: Colors.blue),
                title: const Text('Bulk Import (CSV)', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Columns: Title, Price, Turnaround, Type (PACKAGE/SINGLE), Includes (use ; separator)'),
                onTap: () {
                  Navigator.pop(context);
                  _handleBulkImport(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    listenForAsyncError(context, ref, labTestProvider);
    final labTestsAsync = ref.watch(labTestProvider);

    final isWide = ResponsiveSplitPane.isWide(context);

    return Scaffold(
      appBar: AdminAppBar(
        title: 'Lab Tests',
        icon: Icons.biotech,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(labTestProvider),
          ),
          IconButton(
            icon: const Icon(Icons.file_download),
            tooltip: 'Download CSV',
            onPressed: () async {
              if (!labTestsAsync.hasValue) return;

              final tests = labTestsAsync.value!;
              final List<List<dynamic>> csvData = [
                ['ID', 'Type', 'Title', 'Price', 'Turnaround Time', 'Includes'],
                ...tests.map((t) => [
                  t.id,
                  t.type,
                  t.title,
                  t.price,
                  t.turnaroundTime,
                  t.includes.join(';'),
                ]),
              ];

              final String csvString = Csv().encode(csvData);
              final Uint8List bytes = utf8.encoder.convert(csvString);

              try {
                await FilePicker.saveFile(
                  fileName: 'lab_tests_catalog.csv',
                  bytes: bytes,
                  type: FileType.custom,
                  allowedExtensions: ['csv'],
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('CSV download complete')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error downloading CSV: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
      floatingActionButton: (isWide && _editingTest != null)
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              onPressed: () => _showActionSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Add New...'),
            ),
      body: ResponsiveSplitPane(
        sidePanel: _editingTest != null
            ? AddLabTestDialog(
                key: ValueKey(_editingTest!.id),
                isPackage: _editingTest!.type == 'PACKAGE',
                existingTest: _editingTest,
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
                    title: 'Single Tests',
                    value: ref.read(labTestProvider.notifier).singleCount
                            ?.toString() ??
                        labTestsAsync.maybeWhen(
                          data: (list) => list
                              .where((t) => t.type != 'PACKAGE')
                              .length
                              .toString(),
                          orElse: () => '-',
                        ),
                    icon: Icons.science,
                    iconColor: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminStatCard(
                    title: 'Health Packages',
                    value: ref.read(labTestProvider.notifier).packageCount
                            ?.toString() ??
                        labTestsAsync.maybeWhen(
                          data: (list) => list
                              .where((t) => t.type == 'PACKAGE')
                              .length
                              .toString(),
                          orElse: () => '-',
                        ),
                    icon: Icons.medical_services,
                    iconColor: AppTheme.pricePink,
                  ),
                ),
              ],
            ),
          ),
          // Server-side debounced search bar for lab tests & packages.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search lab tests or packages...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Clear search',
                        onPressed: _clearSearch,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: labTestsAsync.when(
          loading: () => const NeumorphicLoader(),
          error: (error, stack) => ErrorFallbackView(
            message: 'Unable to load lab tests.',
            onRetry: () => ref.invalidate(labTestProvider),
          ),
          data: (tests) {
            final filteredTests = tests;

            if (filteredTests.isEmpty) {
              if (_searchQuery.trim().isNotEmpty) {
                return Center(
                  child: Text(
                    'No lab tests found for "$_searchQuery"',
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                );
              }
              return const Center(
                child: Text(
                  'No Lab Tests configured yet.',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textSecondary,
                  ),
                ),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 500;
                final notifier = ref.read(labTestProvider.notifier);
                final showLoadMore = notifier.hasMore;

                return RefreshIndicator(
                  color: AppTheme.primaryGreen,
                  onRefresh: () async {
                    await ref
                        .refresh(labTestProvider.future)
                        .then<void>((_) {}, onError: (_) {});
                  },
                  child: ListView.separated(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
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
                    final isPackage = test.type == 'PACKAGE';

                    final actionButtons = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: AppTheme.accentGreen),
                          tooltip: 'Edit',
                          onPressed: () {
                            if (isWide) {
                              setState(() => _editingTest = test);
                            } else {
                              showDialog(
                                context: context,
                                builder: (context) => AddLabTestDialog(
                                  isPackage: isPackage,
                                  existingTest: test,
                                ),
                              );
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: 'Delete',
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                backgroundColor: AppTheme.backgroundColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: const Text(
                                  'Delete Lab Test',
                                  style: TextStyle(
                                    color: AppTheme.primaryGreen,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                content: Text(
                                  'Are you sure you want to delete ${test.title}? This action cannot be undone.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text(
                                      'Cancel',
                                      style: TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      try {
                                        await ref
                                            .read(labTestProvider.notifier)
                                            .deleteLabTest(test.id);
                                        if (context.mounted) {
                                          Navigator.pop(context);
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          Navigator.pop(context);
                                          showErrorSnackBar(context, e);
                                        }
                                      }
                                    },
                                    child: const Text(
                                      'Delete',
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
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
                                Container(
                                  padding: EdgeInsets.all(isCompact ? 10 : 12),
                                  decoration: BoxDecoration(
                                    color: isPackage
                                        ? AppTheme.pricePink
                                            .withValues(alpha: 0.1)
                                        : AppTheme.accentGreen
                                            .withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isPackage
                                        ? Icons.medical_services
                                        : Icons.science,
                                    size: isCompact ? 20 : 24,
                                    color: isPackage
                                        ? AppTheme.pricePink
                                        : AppTheme.primaryGreen,
                                  ),
                                ),
                                SizedBox(width: isCompact ? 12 : 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        test.title,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: isCompact ? 16 : 18,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '₹${test.price} • Turnaround: ${test.turnaroundTime}',
                                        style: TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: isCompact ? 12 : 13,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 4,
                                        runSpacing: 4,
                                        children: test.includes
                                            .map(
                                              (inc) => Chip(
                                                label: Text(
                                                  inc,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding: EdgeInsets.zero,
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!isCompact) ...[
                                  const SizedBox(width: 8),
                                  actionButtons,
                                ],
                              ],
                            ),
                            if (isCompact) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: actionButtons,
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
    );
  }
}

