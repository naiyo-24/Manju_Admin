import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/lab_test.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/custom_dropdown.dart';

class LabBookingTestCart extends StatelessWidget {
  final AsyncValue<List<LabTest>> labTestsAsync;
  final String? selectedTestId;
  final List<Map<String, dynamic>> cartItems;
  final double totalAmount;
  final ValueChanged<String?> onSelectTest;
  final void Function(String id, String title, double price, String type) onAddTest;
  final ValueChanged<String> onRemoveTest;
  final VoidCallback onRetryTests;

  const LabBookingTestCart({
    super.key,
    required this.labTestsAsync,
    required this.selectedTestId,
    required this.cartItems,
    required this.totalAmount,
    required this.onSelectTest,
    required this.onAddTest,
    required this.onRemoveTest,
    required this.onRetryTests,
  });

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
        labTestsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Row(
            children: [
              const Expanded(
                child: Text(
                  'Unable to load lab tests.',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
              TextButton(
                onPressed: onRetryTests,
                child: const Text('Retry'),
              ),
            ],
          ),
          data: (tests) {
            if (tests.isEmpty) {
              return const Text(
                'No tests available in catalog.',
                style: TextStyle(fontStyle: FontStyle.italic),
              );
            }

            return Row(
              children: [
                Expanded(
                  child: CustomDropdown<String>(
                    value: selectedTestId,
                    hint: '--Select Test--',
                    items: tests
                        .map(
                          (t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(
                              '${t.title} (₹${t.price})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: onSelectTest,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle,
                    color: AppTheme.primaryGreen,
                    size: 36,
                  ),
                  onPressed: selectedTestId == null
                      ? null
                      : () {
                          final selectedTest =
                              tests.firstWhere((t) => t.id == selectedTestId);
                          onAddTest(
                            selectedTest.id,
                            selectedTest.title,
                            selectedTest.price,
                            selectedTest.type,
                          );
                        },
                ),
              ],
            );
          },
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
