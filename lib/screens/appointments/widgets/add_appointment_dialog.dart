import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../models/appointment.dart';
import '../../../providers/appointment_provider.dart';
import '../../../providers/doctor_provider.dart';
import '../../../services/appointment_service.dart';
import '../../../widgets/custom_dropdown.dart';
import '../../../widgets/responsive_split_pane.dart';

class AddAppointmentDialog extends ConsumerStatefulWidget {
  final Appointment? existingAppointment;
  final bool embedded;
  final VoidCallback? onClose;

  const AddAppointmentDialog({
    super.key,
    this.existingAppointment,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<AddAppointmentDialog> createState() => _AddAppointmentDialogState();
}

class _AddAppointmentDialogState extends ConsumerState<AddAppointmentDialog> {
  final _formKey = GlobalKey<FormState>();
  String? selectedDoctorId;
  DateTime? selectedDate = DateTime.now();
  Uint8List? _prescriptionBytes;
  String? _prescriptionFileName;
  String selectedStatus = 'PENDING_CONFIRMATION';
  String? selectedGender;
  
  final nameController = TextEditingController();
  final userIdController = TextEditingController();
  final ageController = TextEditingController();
  final adminNotesController = TextEditingController();
  bool _isLoading = false;
  bool _isDeleting = false;

  bool get _isEditing => widget.existingAppointment != null;

  @override
  void initState() {
    super.initState();
    _syncFromAppointment(widget.existingAppointment);
  }

  @override
  void didUpdateWidget(covariant AddAppointmentDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existingAppointment?.id != widget.existingAppointment?.id) {
      _syncFromAppointment(widget.existingAppointment);
    }
  }

  void _syncFromAppointment(Appointment? existing) {
    _prescriptionBytes = null;
    _prescriptionFileName = null;
    if (existing != null) {
      selectedDoctorId = existing.doctorId;
      selectedDate = existing.preferredDate;
      selectedStatus = existing.status.toUpperCase();
      final knownPhone = existing.displayPhone;
      userIdController.text = knownPhone ?? 'Loading...';
      if (knownPhone == null && existing.userId.isNotEmpty) {
        _resolveUserPhone(existing);
      } else if (knownPhone == null) {
        userIdController.text = 'Not Available';
      }
      nameController.text = existing.formDetails?['patient_name']?.toString() ?? '';
      ageController.text = existing.formDetails?['age']?.toString() ?? '';
      final gender = existing.formDetails?['gender']?.toString() ?? '';
      selectedGender = const ['Male', 'Female', 'Other'].contains(gender) ? gender : null;
      adminNotesController.text = existing.adminNotes ?? '';
    } else {
      selectedDoctorId = null;
      selectedDate = DateTime.now();
      selectedStatus = 'PENDING_CONFIRMATION';
      selectedGender = null;
      userIdController.clear();
      nameController.clear();
      ageController.clear();
      adminNotesController.clear();
    }
  }

  Future<void> _resolveUserPhone(Appointment existing) async {
    final phone = await AppointmentService().getUserPhoneById(existing.userId);
    if (!mounted || widget.existingAppointment?.id != existing.id) return;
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
    final existing = widget.existingAppointment;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Appointment?',
          style: TextStyle(color: AppTheme.primaryGreen),
        ),
        content: const Text(
          'Are you sure you want to delete this appointment? This action cannot be undone.',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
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
      await ref.read(appointmentProvider.notifier).deleteAppointment(existing.id);
      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Widget _buildTextField(
    String hint,
    IconData icon, {
    int maxLines = 1,
    TextEditingController? controller,
    TextInputType? keyboardType,
    bool readOnly = false,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: AppTheme.shadowInsetDark, offset: Offset(3, 3), blurRadius: 6, spreadRadius: -2),
          BoxShadow(color: Colors.white, offset: Offset(-3, -3), blurRadius: 6, spreadRadius: 1),
        ],
      ),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        readOnly: readOnly,
        validator: validator,
        decoration: InputDecoration(
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 16, right: 12),
            child: Icon(icon, color: AppTheme.primaryGreen.withValues(alpha: 0.8), size: 22),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 48),
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.textSecondary.withValues(alpha: 0.6)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final doctorsAsync = ref.watch(doctorProvider);

    final formBody = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(8, 8, 8, widget.embedded ? 84 : 8),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.promoGradientStart, AppTheme.promoGradientEnd],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: AppTheme.promoGradientEnd.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: const Icon(Icons.calendar_month, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing ? 'Edit Appointment' : 'Book Appointment',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.primaryGreen, letterSpacing: -0.5),
                        ),
                        Text(
                          _isEditing ? 'Update scheduled visit and patient details.' : 'Schedule a visit and fill patient details.',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (widget.embedded)
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                      tooltip: 'Close',
                      onPressed: (_isLoading || _isDeleting) ? null : _closeForm,
                    ),
                ],
              ),
              const SizedBox(height: 24),
              
              // Doctor Selection
              Builder(
                builder: (context) {
                  final doctors = doctorsAsync.value ?? const [];
                  final seenIds = <String>{};
                  final uniqueDoctors = doctors
                      .where((d) => seenIds.add(d.id))
                      .toList();
                  final hasSelected = selectedDoctorId != null &&
                      selectedDoctorId!.isNotEmpty;
                  final missingSelected = hasSelected &&
                      !seenIds.contains(selectedDoctorId);

                  final items = <DropdownMenuItem<String>>[
                    if (missingSelected)
                      DropdownMenuItem<String>(
                        value: selectedDoctorId,
                        child: Text(
                          'Assigned Doctor (${selectedDoctorId!.length > 8 ? selectedDoctorId!.substring(0, 8) : selectedDoctorId!})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ...uniqueDoctors.map(
                      (doc) => DropdownMenuItem<String>(
                        value: doc.id,
                        child: Text(
                          '${doc.name} - ${doc.displaySpecialty}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ];

                  final dropdownValue =
                      (hasSelected && items.any((i) => i.value == selectedDoctorId))
                          ? selectedDoctorId
                          : null;

                  return CustomDropdown<String>(
                    value: dropdownValue,
                    hint: '--Select Doctor--',
                    items: items,
                    onChanged: (val) => setState(() => selectedDoctorId = val),
                  );
                },
              ),
              const SizedBox(height: 16),
              
              // Date Picker & Status
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (date != null) {
                          setState(() {
                            selectedDate = date;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(color: AppTheme.shadowInsetDark, offset: Offset(3, 3), blurRadius: 6, spreadRadius: -2),
                            BoxShadow(color: Colors.white, offset: Offset(-3, -3), blurRadius: 6, spreadRadius: 1),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, color: AppTheme.primaryGreen.withValues(alpha: 0.8)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                selectedDate == null 
                                    ? 'Date (Optional)' 
                                    : DateFormat('MMM dd, yyyy').format(selectedDate!),
                                style: const TextStyle(fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomDropdown<String>(
                      value: selectedStatus,
                      hint: '--Select Status--',
                      items: const [
                        DropdownMenuItem(value: 'PENDING_CONFIRMATION', child: Text('Pending Confirmation')),
                        DropdownMenuItem(value: 'CONFIRMED', child: Text('Confirmed')),
                        DropdownMenuItem(value: 'COMPLETED', child: Text('Completed')),
                        DropdownMenuItem(value: 'CANCELLED', child: Text('Cancelled')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => selectedStatus = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Patient Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
              const SizedBox(height: 12),
              
              // Patient Details
              _buildTextField(
                _isEditing ? 'Phone Number' : 'Phone Number / User ID (Required)',
                Icons.phone,
                controller: userIdController,
                keyboardType: TextInputType.phone,
                readOnly: _isEditing,
                validator: (v) {
                  if (_isEditing) return null;
                  final raw = v?.trim() ?? '';
                  if (raw.isEmpty) return 'User ID or Phone Number is required';
                  final isUuid = RegExp(
                    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
                  ).hasMatch(raw);
                  final normalized = raw.replaceAll(RegExp(r'[\s-]'), '');
                  final isPhone = RegExp(r'^(\+91|0)?\d{10}$').hasMatch(normalized);
                  if (!isUuid && !isPhone) {
                    return 'Enter a valid UUID or 10-digit phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildTextField(
                'Patient Name',
                Icons.person,
                controller: nameController,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Patient name is required' : null,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildTextField(
                      'Age (Optional)',
                      Icons.cake,
                      controller: ageController,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        final parsed = int.tryParse(v.trim());
                        if (parsed == null || parsed <= 0 || parsed > 130) {
                          return 'Invalid age';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomDropdown<String>(
                      value: selectedGender,
                      hint: '--Select Gender--',
                      items: const [
                        DropdownMenuItem(value: 'Male', child: Text('Male')),
                        DropdownMenuItem(value: 'Female', child: Text('Female')),
                        DropdownMenuItem(value: 'Other', child: Text('Other')),
                      ],
                      onChanged: (val) => setState(() => selectedGender = val),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildTextField('Admin Notes (Optional)', Icons.admin_panel_settings_outlined, maxLines: 2, controller: adminNotesController),
              const SizedBox(height: 16),
              // Optional Prescription File Picker (uploaded after appointment is saved)
              InkWell(
                onTap: _isLoading
                    ? null
                    : () async {
                        final result = await FilePicker.pickFile(
                          type: FileType.custom,
                          allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
                        );
                        if (result != null) {
                          final bytes = await result.readAsBytes();
                          if (bytes.isNotEmpty && mounted) {
                            setState(() {
                              _prescriptionBytes = bytes;
                              _prescriptionFileName = result.name;
                            });
                          }
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.accentGreen.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.upload_file, color: AppTheme.primaryGreen),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _prescriptionFileName ??
                              'Upload Prescription (PDF/Image, Optional)',
                          style: const TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (_prescriptionFileName != null)
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: AppTheme.pricePink,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _prescriptionBytes = null;
                              _prescriptionFileName = null;
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              
              // Action Buttons
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (_isEditing)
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
                            (_isLoading || _isDeleting) ? null : _confirmAndDelete,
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
                    TextButton(
                      onPressed: (_isLoading || _isDeleting) ? null : _closeForm,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                        elevation: 8,
                        shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: (_isLoading ||
                              _isDeleting ||
                              widget.existingAppointment?.status
                                      .toUpperCase() ==
                                  'CANCELLED')
                          ? null
                          : () async {
                        if (!_formKey.currentState!.validate()) return;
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
                      
                      setState(() => _isLoading = true);
                      try {
                        final formDetailsMap = <String, dynamic>{
                          'patient_name': nameController.text.trim(),
                          'age': ageController.text.trim(),
                          'gender': selectedGender ?? '',
                          if (_isEditing &&
                              widget.existingAppointment?.formDetails?['notes'] != null &&
                              widget.existingAppointment!.formDetails!['notes']
                                  .toString()
                                  .trim()
                                  .isNotEmpty)
                            'notes': widget.existingAppointment!.formDetails!['notes'],
                          if (!_isEditing && !isUuid && resolvedInput.isNotEmpty)
                            'phone': resolvedInput,
                          if (_isEditing &&
                              (widget.existingAppointment?.displayPhone != null))
                            'phone': widget.existingAppointment!.displayPhone,
                        };

                        if (_isEditing) {
                          final updatedAppt = widget.existingAppointment!.copyWith(
                            doctorId: selectedDoctorId ?? widget.existingAppointment!.doctorId,
                            preferredDate: selectedDate ?? widget.existingAppointment!.preferredDate,
                            status: selectedStatus,
                            formDetails: formDetailsMap,
                            adminNotes: adminNotesController.text.trim(),
                          );
                          final saved = await ref
                              .read(appointmentProvider.notifier)
                              .editAppointment(updatedAppt);
                          if (_prescriptionBytes != null) {
                            await ref
                                .read(appointmentProvider.notifier)
                                .uploadPrescription(
                                  saved.id,
                                  _prescriptionBytes!,
                                  _prescriptionFileName ?? 'prescription.pdf',
                                );
                          }
                        } else {
                          final newAppt = Appointment(
                            id: '',
                            userId: resolvedInput,
                            doctorId: selectedDoctorId ?? 'unknown_doctor',
                            preferredDate: selectedDate ?? DateTime.now(),
                            status: selectedStatus,
                            formDetails: formDetailsMap,
                            adminNotes: adminNotesController.text.trim(),
                          );
                          final created = await ref
                              .read(appointmentProvider.notifier)
                              .addAppointment(
                                newAppt,
                                patientName: nameController.text.trim(),
                              );
                          if (created != null && _prescriptionBytes != null) {
                            await ref
                                .read(appointmentProvider.notifier)
                                .uploadPrescription(
                                  created.id,
                                  _prescriptionBytes!,
                                  _prescriptionFileName ?? 'prescription.pdf',
                                );
                          }
                        }
                        if (context.mounted) _closeForm();
                      } catch (e) {
                        if (context.mounted) showErrorSnackBar(context, e);
                      } finally {
                        if (context.mounted) setState(() => _isLoading = false);
                      }
                    },
                    child: _isLoading 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(_isEditing ? 'Save Changes' : 'Save Booking', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        );

    if (widget.embedded) {
      return EmbeddedPanelContainer(child: formBody);
    }

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
      ),
      elevation: 20,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 550),
        padding: const EdgeInsets.all(24),
        child: formBody,
      ),
    );
  }
}
