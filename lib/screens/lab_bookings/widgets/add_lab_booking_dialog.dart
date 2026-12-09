import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../themes/app_theme.dart';
import '../../../models/lab_booking.dart';
import '../../../providers/lab_booking_provider.dart';
import '../../../providers/lab_test_provider.dart';
import '../../../widgets/custom_dropdown.dart';

class AddLabBookingDialog extends ConsumerStatefulWidget {
  final LabBooking? existingBooking;

  const AddLabBookingDialog({super.key, this.existingBooking});

  @override
  ConsumerState<AddLabBookingDialog> createState() => _AddLabBookingDialogState();
}

class _AddLabBookingDialogState extends ConsumerState<AddLabBookingDialog> {
  final _formKey = GlobalKey<FormState>();
  
  final nameController = TextEditingController();
  final userIdController = TextEditingController();
  final ageController = TextEditingController();
  final genderController = TextEditingController();
  final notesController = TextEditingController();
  
  DateTime selectedDate = DateTime.now();
  String selectedStatus = 'PENDING_CONFIRMATION';
  bool _isSubmitting = false;
  
  // Real cart using LabTest id and properties
  List<Map<String, dynamic>> cartItems = [];
  String? _selectedTestId;

  bool get _isEditing => widget.existingBooking != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBooking;
    if (existing != null) {
      userIdController.text = existing.userId;
      nameController.text = existing.formDetails?['patient_name']?.toString() ?? '';
      ageController.text = existing.formDetails?['age']?.toString() ?? '';
      genderController.text = existing.formDetails?['gender']?.toString() ?? '';
      notesController.text = existing.formDetails?['notes']?.toString() ?? '';
      selectedDate = existing.preferredDate;
      selectedStatus = existing.status.toUpperCase();
      cartItems = existing.bookedItems
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
  }

  Widget _buildTextField(String label, IconData icon, {int maxLines = 1, TextEditingController? controller, bool readOnly = false}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      readOnly: readOnly,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppTheme.accentGreen),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppTheme.accentGreen.withValues(alpha: 0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppTheme.accentGreen.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.primaryGreen, width: 2),
        ),
      ),
    );
  }

  void _addTestToCart(String id, String title, double price, String type) {
    if (!cartItems.any((item) => item['id'] == id)) {
      setState(() {
        cartItems.add({
          'id': id,
          'title': title,
          'price': price,
          'type': type,
        });
        _selectedTestId = null; // Reset selection
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Test already added to booking.')),
      );
    }
  }

  void _removeTestFromCart(String id) {
    setState(() {
      cartItems.removeWhere((item) => item['id'] == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalAmount = cartItems.fold(
      0.0,
      (sum, item) => sum + ((item['price'] as num?)?.toDouble() ?? 0.0),
    );
    final labTestsAsync = ref.watch(labTestProvider);

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 750),
        padding: const EdgeInsets.all(32),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isEditing ? 'Edit Lab Booking' : 'Add Lab Booking',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.primaryGreen),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView(
                  children: [
                    // Patient Details
                    const Text('Patient Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                    const SizedBox(height: 12),
                    _buildTextField(
                      'Phone Number / User ID (Required)',
                      Icons.phone,
                      controller: userIdController,
                      readOnly: _isEditing,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField('Patient Name (Optional)', Icons.person, controller: nameController),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _buildTextField('Age (Optional)', Icons.cake, controller: ageController)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildTextField('Gender (Optional)', Icons.people, controller: genderController)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // Date
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: AppTheme.primaryGreen,
                                  onPrimary: Colors.white,
                                  onSurface: AppTheme.primaryGreen,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppTheme.accentGreen.withValues(alpha: 0.5)),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today, color: AppTheme.accentGreen),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Preferred Date: ${DateFormat('MMM dd, yyyy').format(selectedDate)}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Status Dropdown
                    CustomDropdown<String>(
                      value: ['PENDING_CONFIRMATION', 'AGENT_ASSIGNED', 'REPORT_READY', 'CANCELLED'].contains(selectedStatus)
                          ? selectedStatus
                          : null,
                      hint: '--Select Status--',
                      items: ['PENDING_CONFIRMATION', 'AGENT_ASSIGNED', 'REPORT_READY', if (_isEditing) 'CANCELLED']
                          .map((s) => DropdownMenuItem(value: s, child: Text(s.replaceAll('_', ' '))))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => selectedStatus = val);
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    const Text('Select Lab Tests', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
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
                            onPressed: () => ref.invalidate(labTestProvider),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                      data: (tests) {
                        if (tests.isEmpty) {
                          return const Text('No tests available in catalog.', style: TextStyle(fontStyle: FontStyle.italic));
                        }
                        
                        return Row(
                          children: [
                            Expanded(
                              child: CustomDropdown<String>(
                                value: _selectedTestId,
                                hint: '--Select Test--',
                                items: tests.map((t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Text(
                                    '${t.title} (₹${t.price})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )).toList(),
                                onChanged: (val) {
                                  setState(() => _selectedTestId = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.add_circle, color: AppTheme.primaryGreen, size: 36),
                              onPressed: _selectedTestId == null ? null : () {
                                final selectedTest = tests.firstWhere((t) => t.id == _selectedTestId);
                                _addTestToCart(selectedTest.id, selectedTest.title, selectedTest.price, selectedTest.type);
                              },
                            ),
                          ],
                        );
                      }
                    ),

                    const SizedBox(height: 12),
                    
                    if (cartItems.isEmpty)
                      const Text('Cart is empty', style: TextStyle(color: Colors.red, fontStyle: FontStyle.italic))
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
                            ...cartItems.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text(item['title'])),
                                  Text('₹${item['price']}'),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () => _removeTestFromCart(item['id']),
                                    child: const Icon(Icons.close, color: Colors.red, size: 18),
                                  )
                                ],
                              ),
                            )),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                                Text('₹$totalAmount', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                    const SizedBox(height: 16),
                    _buildTextField('Additional Notes (Optional)', Icons.description, maxLines: 3, controller: notesController),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // Action Buttons
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryGreen,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _isSubmitting ? null : () async {
                        if (cartItems.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please add at least one test to booking.')),
                          );
                          return;
                        }

                        final inputUserId = userIdController.text.trim();
                        if (inputUserId.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a User ID or Phone Number')),
                          );
                          return;
                        }
                        
                        final isUuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(inputUserId);
                        final normalizedPhone = inputUserId.replaceAll(RegExp(r'[\s-]'), '');
                        final isPhone = RegExp(r'^(\+91|0)?\d{10}$').hasMatch(normalizedPhone);
                        if (!isUuid && !isPhone) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a valid UUID or a 10-digit phone number.')),
                          );
                          return;
                        }
                        final resolvedInput = isUuid
                            ? inputUserId
                            : normalizedPhone.substring(normalizedPhone.length - 10);

                        setState(() => _isSubmitting = true);
                        try {
                          final formDetailsMap = {
                            'patient_name': nameController.text.trim(),
                            'age': ageController.text.trim(),
                            'gender': genderController.text.trim(),
                            'notes': notesController.text.trim(),
                          };

                          if (_isEditing) {
                            final updatedBooking = widget.existingBooking!.copyWith(
                              bookedItems: cartItems,
                              status: selectedStatus,
                              totalAmount: totalAmount,
                              preferredDate: selectedDate,
                              formDetails: formDetailsMap,
                            );
                            await ref.read(labBookingProvider.notifier).editLabBooking(updatedBooking);
                          } else {
                            final booking = LabBooking(
                              id: '', // generated in notifier
                              userId: resolvedInput,
                              paymentMethod: 'COD',
                              bookedItems: cartItems,
                              status: selectedStatus,
                              totalAmount: totalAmount,
                              preferredDate: selectedDate,
                              createdAt: DateTime.now(),
                              formDetails: formDetailsMap,
                            );
                            await ref.read(labBookingProvider.notifier).addLabBooking(booking);
                          }

                          if (context.mounted) Navigator.pop(context);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error saving booking: $e')),
                            );
                          }
                        } finally {
                          if (context.mounted) setState(() => _isSubmitting = false);
                        }
                      },
                      child: _isSubmitting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(_isEditing ? 'Save Changes' : 'Create Lab Booking', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

