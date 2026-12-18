import 'package:flutter/material.dart';
import '../../../themes/app_theme.dart';

class LabBookingPatientFields extends StatelessWidget {
  final bool isEditing;
  final TextEditingController userIdController;
  final TextEditingController nameController;
  final TextEditingController ageController;
  final TextEditingController genderController;
  final Widget Function(
    String label,
    IconData icon, {
    int maxLines,
    TextEditingController? controller,
    bool readOnly,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) buildTextField;

  const LabBookingPatientFields({
    super.key,
    required this.isEditing,
    required this.userIdController,
    required this.nameController,
    required this.ageController,
    required this.genderController,
    required this.buildTextField,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Patient Details',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGreen,
          ),
        ),
        const SizedBox(height: 12),
        buildTextField(
          isEditing ? 'Phone Number' : 'Phone Number / User ID (Required)',
          Icons.phone,
          controller: userIdController,
          readOnly: isEditing,
          validator: (v) {
            if (isEditing) return null;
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
        buildTextField(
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
              child: buildTextField(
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
              child: buildTextField(
                'Gender (Optional)',
                Icons.people,
                controller: genderController,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
