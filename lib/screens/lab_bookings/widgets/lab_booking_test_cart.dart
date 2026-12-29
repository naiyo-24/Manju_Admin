import 'dart:async';
import 'package:flutter/material.dart';
import '../../../models/lab_test.dart';
import '../../../services/lab_test_service.dart';
import '../../../themes/app_theme.dart';

class LabBookingTestCart extends StatelessWidget {
  final List<Map<String, dynamic>> cartItems;
  final double totalAmount;
  final void Function(String id, String title, double price, String type)
      onAddTest;
  final ValueChanged<String> onRemoveTest;

  const LabBookingTestCart({
    super.key,
    required this.cartItems,
    required this.totalAmount,
    required this.onAddTest,
    required this.onRemoveTest,
  });

  Future<void> _openTestPicker(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _LabTestSearchPickerDialog(
        initialSelectedIds: cartItems.map((e) => e['id'].toString()).toSet(),
        onAddTest: onAddTest,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Lab Tests',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGreen,
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => _openTestPicker(context),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.primaryGreen.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.shadowDark.withValues(alpha: 0.35),
                  offset: const Offset(3, 3),
                  blurRadius: 8,
                ),
                const BoxShadow(
                  color: Colors.white,
                  offset: Offset(-3, -3),
                  blurRadius: 8,
                ),
              ],
            ),
            child: const Row(
              children: [
                Icon(Icons.search, color: AppTheme.primaryGreen, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Search & add lab tests or packages...',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  Icons.add_circle,
                  color: AppTheme.primaryGreen,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (cartItems.isEmpty)
          const Text(
            'Cart is empty',
            style: TextStyle(color: Colors.red, fontStyle: FontStyle.italic),
          )
        else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.accentGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...cartItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(item['title'])),
                        Text('₹${item['price']}'),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => onRemoveTest(item['id']),
                          child: const Icon(
                            Icons.close,
                            color: Colors.red,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '₹$totalAmount',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Server-side searchable and paginated picker for 1,200+ lab tests & packages.
class _LabTestSearchPickerDialog extends StatefulWidget {
  final Set<String> initialSelectedIds;
  final void Function(String id, String title, double price, String type)
      onAddTest;

  const _LabTestSearchPickerDialog({
    required this.initialSelectedIds,
    required this.onAddTest,
  });

  @override
  State<_LabTestSearchPickerDialog> createState() =>
      _LabTestSearchPickerDialogState();
}

class _LabTestSearchPickerDialogState
    extends State<_LabTestSearchPickerDialog> {
  static const int _pageSize = 30;
  final LabTestService _service = LabTestService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final Set<String> _addedIds;
  Timer? _debounce;
  String _activeQuery = '';
  List<LabTest> _items = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _addedIds = Set<String>.from(widget.initialSelectedIds);
    _scrollController.addListener(_onScroll);
    _fetchFirstPage('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isLoading || _isLoadingMore || !_hasMore) {
      return;
    }
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _fetchFirstPage(value.trim());
    });
  }

  Future<void> _fetchFirstPage(String query) async {
    setState(() {
      _activeQuery = query;
      _isLoading = true;
      _error = null;
      _hasMore = true;
    });

    try {
      final results = query.isEmpty
          ? await _service.getLabTests(limit: _pageSize, skip: 0)
          : await _service.searchLabTests(query, limit: _pageSize, offset: 0);

      if (!mounted || _activeQuery != query) return;
      setState(() {
        _items = results;
        _hasMore = results.length >= _pageSize;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || _activeQuery != query) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    final queryAtStart = _activeQuery;
    setState(() => _isLoadingMore = true);

    try {
      final offset = _items.length;
      final nextBatch = queryAtStart.isEmpty
          ? await _service.getLabTests(limit: _pageSize, skip: offset)
          : await _service.searchLabTests(
              queryAtStart,
              limit: _pageSize,
              offset: offset,
            );

      if (!mounted || _activeQuery != queryAtStart) return;
      final existingIds = _items.map((e) => e.id).toSet();
      final uniqueNew =
          nextBatch.where((item) => !existingIds.contains(item.id)).toList();

      setState(() {
        _items = [..._items, ...uniqueNew];
        _hasMore = nextBatch.length >= _pageSize;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted || _activeQuery != queryAtStart) return;
      setState(() => _isLoadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.biotech, color: AppTheme.primaryGreen),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Select Lab Tests & Packages',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search lab tests by name or sub-test...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppTheme.primaryGreen,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _fetchFirstPage('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.7),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.primaryGreen,
                        ),
                      )
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppTheme.pricePink,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: () =>
                                      _fetchFirstPage(_activeQuery),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          )
                        : _items.isEmpty
                            ? Center(
                                child: Text(
                                  _activeQuery.isNotEmpty
                                      ? 'No lab tests found for "$_activeQuery".'
                                      : 'No lab tests available.',
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                controller: _scrollController,
                                itemCount: _items.length + (_hasMore ? 1 : 0),
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  if (index == _items.length) {
                                    return const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 14),
                                      child: Center(
                                        child: SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: AppTheme.primaryGreen,
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  final test = _items[index];
                                  final isAdded = _addedIds.contains(test.id);
                                  final isPackage = test.type == 'PACKAGE';

                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    title: Text(
                                      test.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${isPackage ? 'Package' : 'Single Test'} • ₹${test.price.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    trailing: isAdded
                                        ? const Chip(
                                            avatar: Icon(
                                              Icons.check_circle,
                                              size: 16,
                                              color: AppTheme.primaryGreen,
                                            ),
                                            label: Text(
                                              'Added',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: AppTheme.primaryGreen,
                                              ),
                                            ),
                                          )
                                        : ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppTheme.primaryGreen,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 8,
                                              ),
                                            ),
                                            onPressed: () {
                                              widget.onAddTest(
                                                test.id,
                                                test.title,
                                                test.price,
                                                test.type,
                                              );
                                              setState(
                                                () => _addedIds.add(test.id),
                                              );
                                            },
                                            icon: const Icon(Icons.add, size: 16),
                                            label: const Text('Add'),
                                          ),
                                  );
                                },
                              ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
