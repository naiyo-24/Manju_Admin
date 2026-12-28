import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../themes/app_theme.dart';
import '../../../models/lab_booking.dart';
import '../../../providers/lab_booking_provider.dart';
import '../../../providers/lab_test_provider.dart';
import '../../../services/appointment_service.dart';
import '../../../widgets/custom_dropdown.dart';
import 'lab_booking_patient_fields.dart';
import 'lab_booking_test_cart.dart';
import '../../../widgets/error_feedback.dart';
import '../../../widgets/responsive_split_pane.dart';

class AddLabBookingDialog extends ConsumerStatefulWidget {
  final LabBooking? existingBooking;
  final bool embedded;
  final VoidCallback? onClose;

  const AddLabBookingDialog({
    super.key,
    this.existingBooking,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<AddLabBookingDialog> createState() => _AddLabBookingDialogState();
}

class _AddLabBookingDialogState extends ConsumerState<AddLabBookingDialog> {
  final _formKey = GlobalKey<FormState>();
  
  final nameController = TextEditingController();
  final userIdController = TextEditingController();
  final ageController = TextEditingController();
  final genderController = TextEditingController();
  final adminNotesController = TextEditingController();
  
  DateTime selectedDate = DateTime.now();
  String selectedStatus = 'PENDING_CONFIRMATION';
  Uint8List? _reportBytes;
  String? _reportFileName;
  bool _isSubmitting = false;
  bool _isDeleting = false;
  
  // Real cart using LabTest id and properties
  List<Map<String, dynamic>> cartItems = [];
  String? _selectedTestId;

  bool get _isEditing => widget.existingBooking != null;

  @override
  void initState() {
    super.initState();
    _syncFromBooking(widget.existingBooking);
  }

  @override
  void didUpdateWidget(covariant AddLabBookingDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existingBooking?.id != widget.existingBooking?.id) {
      _syncFromBooking(widget.existingBooking);
    }
  }

  void _syncFromBooking(LabBooking? existing) {
    _reportBytes = null;
    _reportFileName = null;
    _selectedTestId = null;
    if (existing != null) {
      final knownPhone = existing.displayPhone;
      userIdController.text = knownPhone ?? 'Loading...';
      if (knownPhone == null && existing.userId.isNotEmpty) {
        _resolveUserPhone(existing);
      } else if (knownPhone == null) {
        userIdController.text = 'Not Available';
      }
      nameController.text = existing.formDetails?['patient_name']?.toString() ?? '';
      ageController.text = existing.formDetails?['age']?.toString() ?? '';
      genderController.text = existing.formDetails?['gender']?.toString() ?? '';
      adminNotesController.text = existing.adminNotes ?? '';
      selectedDate = existing.preferredDate;
      selectedStatus = existing.status.toUpperCase();
      cartItems = existing.bookedItems
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } else {
      userIdController.clear();
      nameController.clear();
      ageController.clear();
      genderController.clear();
      adminNotesController.clear();
      selectedDate = DateTime.now();
      selectedStatus = 'PENDING_CONFIRMATION';
      cartItems = [];
    }
  }

  Future<void> _resolveUserPhone(LabBooking existing) async {
    final phone = await AppointmentService().getUserPhoneById(existing.userId);
    if (!mounted || widget.existingBooking?.id != existing.id) return;
    setState(() {
      userIdController.text =
          (phone != null && phone.isNotEmpty) ? phone : 'Not Available';
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    userIdController.dispose();
    ageController.dispose();
    genderController.dispose();
    adminNotesController.dispose();
    super.dispose();
  }

  void _closeForm() {
    if (widget.embedded) {
      widget.onClose?.call();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _confirmAndDelete() async {
    final existing = widget.existingBooking;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Booking?',
          style: TextStyle(color: AppTheme.primaryGreen),
        ),
        content: const Text('Are you sure you want to delete this lab booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'No',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.pricePink,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Yes, Delete',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);
    try {
      await ref.read(labBookingProvider.notifier).deleteLabBooking(existing.id);
      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Widget _buildTextField(
    String label,
    IconData icon, {
    int maxLines = 1,
    TextEditingController? controller,
    bool readOnly = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      readOnly: readOnly,
      keyboardType: keyboardType,
      validator: validator,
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

    final formBody = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isEditing ? 'Edit Lab Booking' : 'Add Lab Booking',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ),
              if (widget.embedded)
                IconButton(
                  icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                  tooltip: 'Close',
                  onPressed: (_isSubmitting || _isDeleting) ? null : _closeForm,
                ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                LabBookingPatientFields(
                  isEditing: _isEditing,
                  userIdController: userIdController,
                  nameController: nameController,
                  ageController: ageController,
                  genderController: genderController,
                  buildTextField: _buildTextField,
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
                    LabBookingTestCart(
                      labTestsAsync: labTestsAsync,
                      selectedTestId: _selectedTestId,
                      cartItems: cartItems,
                      totalAmount: totalAmount,
                      onSelectTest: (val) =>
                          setState(() => _selectedTestId = val),
                      onAddTest: _addTestToCart,
                      onRemoveTest: _removeTestFromCart,
                      onRetryTests: () => ref.invalidate(labTestProvider),
                    ),
                      
                    const SizedBox(height: 16),
                    _buildTextField('Admin Notes (Optional)', Icons.admin_panel_settings_outlined, maxLines: 2, controller: adminNotesController),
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
                    if (_isEditing) ...[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryGreen,
                          side: const BorderSide(color: AppTheme.primaryGreen),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: (_isSubmitting || _isDeleting)
                            ? null
                            : () async {
                                final result = await FilePicker.pickFile(
                                  type: FileType.custom,
                                  allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                                );
                                if (result != null) {
                                  final bytes = await result.readAsBytes();
                                  if (bytes.isNotEmpty && mounted) {
                                    setState(() {
                                      _reportBytes = bytes;
                                      _reportFileName = result.name;
                                      selectedStatus = 'REPORT_READY';
                                    });
                                  }
                                }
                              },
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: Text(
                          _reportFileName ?? 'Upload Report',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.pricePink,
                          side: const BorderSide(color: AppTheme.pricePink),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed:
                            (_isSubmitting || _isDeleting) ? null : _confirmAndDelete,
                        icon: _isDeleting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.delete_outline, size: 18),
                        label: const Text(
                          'Delete',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryGreen,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: (_isSubmitting || _isDeleting) ? null : _closeForm,
                      child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: (_isSubmitting || _isDeleting) ? null : () async {
                        if (!_formKey.currentState!.validate()) return;
                        if (cartItems.isEmpty) {
                          showErrorSnackBar(
                            context,
                            'Please add at least one test to booking.',
                          );
                          return;
                        }

                        String resolvedInput = '';
                        bool isUuid = false;
                        if (!_isEditing) {
                          final inputUserId = userIdController.text.trim();
                          isUuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(inputUserId);
                          final normalizedPhone = inputUserId.replaceAll(RegExp(r'[\s-]'), '');
                          resolvedInput = isUuid
                              ? inputUserId
                              : normalizedPhone.substring(normalizedPhone.length - 10);
                        }

                        setState(() => _isSubmitting = true);
                        try {
                          final formDetailsMap = <String, dynamic>{
                            'patient_name': nameController.text.trim(),
                            'age': ageController.text.trim(),
                            'gender': genderController.text.trim(),
                            if (_isEditing &&
                                widget.existingBooking?.formDetails?['notes'] != null &&
                                widget.existingBooking!.formDetails!['notes']
                                    .toString()
                                    .trim()
                                    .isNotEmpty)
                              'notes': widget.existingBooking!.formDetails!['notes'],
                            if (!_isEditing && !isUuid && resolvedInput.isNotEmpty)
                              'phone': resolvedInput,
                            if (_isEditing &&
                                widget.existingBooking?.displayPhone != null)
                              'phone': widget.existingBooking!.displayPhone,
                          };

                          if (_isEditing) {
                            final updatedBooking = widget.existingBooking!.copyWith(
                              bookedItems: cartItems,
                              status: selectedStatus,
                              totalAmount: totalAmount,
                              preferredDate: selectedDate,
                              formDetails: formDetailsMap,
                              adminNotes: adminNotesController.text.trim(),
                            );
                            await ref.read(labBookingProvider.notifier).editLabBooking(updatedBooking);
                            if (_reportBytes != null) {
                              await ref.read(labBookingProvider.notifier).uploadReport(
                                    updatedBooking.id,
                                    _reportBytes!,
                                    _reportFileName ?? 'report.pdf',
                                  );
                            }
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
                              adminNotes: adminNotesController.text.trim(),
                            );
                            await ref.read(labBookingProvider.notifier).addLabBooking(booking);
                          }

                          if (context.mounted) _closeForm();
                        } catch (e) {
                          if (context.mounted) showErrorSnackBar(context, e);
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
              if (widget.embedded) const SizedBox(height: 64),
            ],
          ),
        );

    if (widget.embedded) {
      return EmbeddedPanelContainer(padding: const EdgeInsets.all(24), child: formBody);
    }

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 750),
        padding: const EdgeInsets.all(32),
        child: formBody,
      ),
    );
  }
}

