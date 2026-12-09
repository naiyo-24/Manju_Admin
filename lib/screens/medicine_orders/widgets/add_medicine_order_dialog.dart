import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/medicine_order.dart';
import '../../../providers/medicine_order_provider.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/custom_dropdown.dart';

class AddMedicineOrderDialog extends ConsumerStatefulWidget {
  const AddMedicineOrderDialog({super.key});

  @override
  ConsumerState<AddMedicineOrderDialog> createState() =>
      _AddMedicineOrderDialogState();
}

class _AddMedicineOrderDialogState
    extends ConsumerState<AddMedicineOrderDialog> {
  final _formKey = GlobalKey<FormState>();

  final _customerSearchController = TextEditingController();
  final _phoneController = TextEditingController();
  final _patientNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  final _adminNotesController = TextEditingController();
  final _totalAmountController = TextEditingController();

  String? _selectedUserId;
  String? _selectedGender;
  String _selectedStatus = 'PENDING_CONFIRMATION';
  Uint8List? _fileBytes;
  String? _fileName;

  bool _isSearchingCustomer = false;
  List<Map<String, dynamic>> _customerMatches = [];
  bool _isSaving = false;

  @override
  void dispose() {
    _customerSearchController.dispose();
    _phoneController.dispose();
    _patientNameController.dispose();
    _ageController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _adminNotesController.dispose();
    _totalAmountController.dispose();
    super.dispose();
  }

  Future<void> _searchCustomers() async {
    final q = _customerSearchController.text.trim();
    if (q.isEmpty) return;
    setState(() => _isSearchingCustomer = true);
    try {
      final results =
          await ref.read(medicineOrderProvider.notifier).searchCustomers(q);
      if (mounted) {
        setState(() => _customerMatches = results);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Customer search failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearchingCustomer = false);
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFile(type: FileType.any);
    if (result == null) return;
    final bytes = await result.readAsBytes();
    if (bytes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selected file is empty.')),
        );
      }
      return;
    }
    if (mounted) {
      setState(() {
        _fileBytes = bytes;
        _fileName = result.name;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fileBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload a prescription file.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(medicineOrderProvider.notifier).createOrder(
            fileBytes: _fileBytes!,
            fileName: _fileName ?? 'prescription',
            phone: _phoneController.text.trim(),
            userId: _selectedUserId,
            patientName: _patientNameController.text.trim(),
            age: _ageController.text.trim(),
            gender: _selectedGender,
            deliveryAddress: _addressController.text.trim(),
            notes: _notesController.text.trim(),
            adminNotes: _adminNotesController.text.trim(),
            totalAmount:
                double.tryParse(_totalAmountController.text.trim()),
            status: _selectedStatus,
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Medicine order created.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Add Medicine Order',
        style: TextStyle(
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Prescription File (Required, any format)
                InkWell(
                  onTap: _isSaving ? null : _pickFile,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.accentGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.accentGreen.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.upload_file,
                          color: AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _fileName ?? 'Upload Prescription File * (Any Format)',
                            style: const TextStyle(
                              color: AppTheme.primaryGreen,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_fileName != null)
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: AppTheme.pricePink,
                              size: 20,
                            ),
                            onPressed: _isSaving
                                ? null
                                : () => setState(() {
                                      _fileBytes = null;
                                      _fileName = null;
                                    }),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Optional Customer Search (`user_id`)
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customerSearchController,
                        decoration: const InputDecoration(
                          labelText: 'Search Existing Customer (Optional)',
                          hintText: 'Name or phone...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _searchCustomers(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _isSearchingCustomer ? null : _searchCustomers,
                      child: _isSearchingCustomer
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Find'),
                    ),
                  ],
                ),
                if (_customerMatches.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 120),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _customerMatches.length,
                      itemBuilder: (ctx, i) {
                        final u = _customerMatches[i];
                        final uid = u['id']?.toString() ?? '';
                        final uName = u['name']?.toString() ?? 'Customer';
                        final uPhone = u['phone']?.toString() ?? '';
                        return ListTile(
                          dense: true,
                          selected: _selectedUserId == uid,
                          title: Text('$uName ($uPhone)'),
                          onTap: () {
                            setState(() {
                              _selectedUserId = uid;
                              if (uPhone.isNotEmpty) {
                                _phoneController.text = uPhone;
                              }
                              if (_patientNameController.text.trim().isEmpty &&
                                  uName.isNotEmpty) {
                                _patientNameController.text = uName;
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],
                if (_selectedUserId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Linked User ID: $_selectedUserId',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.primaryGreen,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _selectedUserId = null),
                          child: const Text('Unlink'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number *',
                    hintText: 'e.g. 9876543210',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Phone is required' : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _patientNameController,
                  decoration: const InputDecoration(
                    labelText: 'Patient Name (Optional)',
                    hintText: 'e.g. Rahul Das',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _ageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Age (Optional)',
                          hintText: 'e.g. 34',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomDropdown<String>(
                        value: _selectedGender,
                        hint: 'Gender',
                        items: const ['Male', 'Female', 'Other']
                            .map(
                              (g) => DropdownMenuItem(value: g, child: Text(g)),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _selectedGender = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Delivery Address (Optional)',
                    hintText: 'Street, Landmark, City',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _totalAmountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Total Amount ₹ (Optional)',
                          hintText: 'e.g. 450',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomDropdown<String>(
                        value: _selectedStatus,
                        hint: 'Status',
                        items: MedicineOrder.allStatuses
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(MedicineOrder.formatStatus(s)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedStatus = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Customer Notes (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _adminNotesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Admin Notes (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Create Order'),
        ),
      ],
    );
  }
}
