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
import '../../../widgets/custom_dropdown.dart';

class AddAppointmentDialog extends ConsumerStatefulWidget {
  final Appointment? existingAppointment;

  const AddAppointmentDialog({super.key, this.existingAppointment});

  @override
  ConsumerState<AddAppointmentDialog> createState() => _AddAppointmentDialogState();
}

class _AddAppointmentDialogState extends ConsumerState<AddAppointmentDialog> {
  String? selectedDoctorId;
  DateTime? selectedDate = DateTime.now();
  Uint8List? _prescriptionBytes;
  String? _prescriptionFileName;
  String selectedStatus = 'PENDING_CONFIRMATION';
  String? selectedGender;
  
  final nameController = TextEditingController();
  final userIdController = TextEditingController();
  final ageController = TextEditingController();
  final notesController = TextEditingController();
  bool _isLoading = false;

  bool get _isEditing => widget.existingAppointment != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAppointment;
    if (existing != null) {
      selectedDoctorId = existing.doctorId;
      selectedDate = existing.preferredDate;
      selectedStatus = existing.status.toUpperCase();
      userIdController.text = existing.userId;
      nameController.text = existing.formDetails?['patient_name']?.toString() ?? '';
      ageController.text = existing.formDetails?['age']?.toString() ?? '';
      final gender = existing.formDetails?['gender']?.toString() ?? '';
      selectedGender = const ['Male', 'Female', 'Other'].contains(gender) ? gender : null;
      notesController.text = existing.formDetails?['notes']?.toString() ?? '';
    }
  }

  Widget _buildTextField(String hint, IconData icon, {int maxLines = 1, TextEditingController? controller, TextInputType? keyboardType, bool readOnly = false}) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: AppTheme.shadowInsetDark, offset: Offset(3, 3), blurRadius: 6, spreadRadius: -2),
          BoxShadow(color: Colors.white, offset: Offset(-3, -3), blurRadius: 6, spreadRadius: 1),
        ],
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        readOnly: readOnly,
        decoration: InputDecoration(
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 16, right: 12, bottom: maxLines == 1 ? 0 : 48),
            child: Icon(icon, color: AppTheme.primaryGreen.withValues(alpha: 0.8), size: 22),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 48),
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.textSecondary.withValues(alpha: 0.6)),
          border: InputBorder.none,
          contentPadding: EdgeInsets.only(left: 0, right: 16, top: maxLines == 1 ? 20 : 16, bottom: maxLines == 1 ? 20 : 16),
        ),
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    final doctorsAsync = ref.watch(doctorProvider);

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
        child: SingleChildScrollView(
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
                ],
              ),
              const SizedBox(height: 24),
              
              // Doctor Selection
              CustomDropdown<String>(
                value: selectedDoctorId,
                hint: '--Select Doctor--',
                items: doctorsAsync.maybeWhen(
                  data: (doctors) {
                    return doctors.map((doc) => DropdownMenuItem(
                      value: doc.id,
                      child: Text('${doc.name} - ${doc.displaySpecialty}'),
                    )).toList();
                  },
                  orElse: () => [],
                ),
                onChanged: (val) => setState(() => selectedDoctorId = val),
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
              _buildTextField('Phone Number / User ID (Required)', Icons.phone, controller: userIdController, keyboardType: TextInputType.phone, readOnly: _isEditing),
              const SizedBox(height: 16),
              _buildTextField('Patient Name (Optional)', Icons.person, controller: nameController),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField('Age (Optional)', Icons.cake, controller: ageController, keyboardType: TextInputType.number),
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
              _buildTextField('Additional Notes (Optional)', Icons.description, maxLines: 3, controller: notesController),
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
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      elevation: 8,
                      shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _isLoading ? null : () async {
                      final inputUserId = userIdController.text.trim();
                      if (inputUserId.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a User ID or Phone Number')));
                        return;
                      }
                      
                      final isUuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(inputUserId);
                      final normalizedPhone = inputUserId.replaceAll(RegExp(r'[\s-]'), '');
                      final isPhone = RegExp(r'^(\+91|0)?\d{10}$').hasMatch(normalizedPhone);
                      if (!isUuid && !isPhone) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a valid UUID or a 10-digit phone number.')));
                        return;
                      }
                      final resolvedInput = isUuid
                          ? inputUserId
                          : normalizedPhone.substring(normalizedPhone.length - 10);
                      
                      setState(() => _isLoading = true);
                      try {
                        final formDetailsMap = {
                          'patient_name': nameController.text.trim(),
                          'age': ageController.text.trim(),
                          'gender': selectedGender ?? '',
                          'notes': notesController.text.trim(),
                        };

                        if (_isEditing) {
                          final updatedAppt = widget.existingAppointment!.copyWith(
                            doctorId: selectedDoctorId ?? widget.existingAppointment!.doctorId,
                            preferredDate: selectedDate ?? widget.existingAppointment!.preferredDate,
                            status: selectedStatus,
                            formDetails: formDetailsMap,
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
                        if (context.mounted) Navigator.pop(context);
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
            ],
          ),
        ),
      ),
    );
  }
}
