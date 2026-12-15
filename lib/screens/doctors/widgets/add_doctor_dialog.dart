import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../models/doctor.dart';
import '../../../providers/doctor_provider.dart';
import '../../../services/api_client.dart';

class AddDoctorDialog extends ConsumerStatefulWidget {
  final Doctor? existingDoctor;
  final bool embedded;
  final VoidCallback? onClose;

  const AddDoctorDialog({
    super.key,
    this.existingDoctor,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<AddDoctorDialog> createState() => _AddDoctorDialogState();
}

class _AddDoctorDialogState extends ConsumerState<AddDoctorDialog> {
  Uint8List? selectedImageBytes;
  final ImagePicker picker = ImagePicker();
  
  final nameController = TextEditingController();
  final hospitalController = TextEditingController();
  final qualificationController = TextEditingController();
  final experienceController = TextEditingController();
  final feeController = TextEditingController();
  final aboutController = TextEditingController();
  String? _selectedSpecialtyKey;
  bool _isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    hospitalController.dispose();
    qualificationController.dispose();
    experienceController.dispose();
    feeController.dispose();
    aboutController.dispose();
    super.dispose();
  }

  bool get _isEditing => widget.existingDoctor != null;

  @override
  void initState() {
    super.initState();
    _syncFromDoctor(widget.existingDoctor);
  }

  @override
  void didUpdateWidget(covariant AddDoctorDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existingDoctor?.id != widget.existingDoctor?.id) {
      _syncFromDoctor(widget.existingDoctor);
    }
  }

  void _syncFromDoctor(Doctor? existing) {
    if (existing != null) {
      nameController.text = existing.name;
      final rawKey = existing.specialtyKey.trim();
      final upperKey = rawKey.toUpperCase();
      _selectedSpecialtyKey = Doctor.specialtyLabels.containsKey(upperKey)
          ? upperKey
          : (rawKey.isNotEmpty ? rawKey : null);
      experienceController.text = existing.experience;
      feeController.text = existing.fee.toStringAsFixed(0);
      aboutController.text = existing.about;
      selectedImageBytes = existing.profilePicture;
    } else {
      nameController.clear();
      hospitalController.clear();
      qualificationController.clear();
      experienceController.clear();
      feeController.clear();
      aboutController.clear();
      selectedImageBytes = null;
      _selectedSpecialtyKey = 'GENERAL_PHYSICIAN';
    }
  }

  void _closeForm() {
    if (widget.embedded) {
      widget.onClose?.call();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  Widget _buildSpecialtyDropdown() {
    final hasLegacyValue = _selectedSpecialtyKey != null &&
        !Doctor.specialtyLabels.containsKey(_selectedSpecialtyKey);

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppTheme.shadowInsetDark,
            offset: Offset(3, 3),
            blurRadius: 6,
            spreadRadius: -2,
          ),
          BoxShadow(
            color: Colors.white,
            offset: Offset(-3, -3),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedSpecialtyKey,
        isExpanded: true,
        dropdownColor: AppTheme.backgroundColor,
        decoration: InputDecoration(
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 16, right: 12),
            child: Icon(
              Icons.local_hospital,
              color: AppTheme.primaryGreen.withValues(alpha: 0.8),
              size: 22,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 48),
          hintText: 'Select Specialty',
          hintStyle: TextStyle(
            color: AppTheme.textSecondary.withValues(alpha: 0.6),
            fontWeight: FontWeight.normal,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.only(
            left: 0,
            right: 16,
            top: 16,
            bottom: 16,
          ),
        ),
        items: [
          if (hasLegacyValue)
            DropdownMenuItem<String>(
              value: _selectedSpecialtyKey,
              child: Text(
                '$_selectedSpecialtyKey (Legacy)',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ...Doctor.specialtyLabels.entries.map(
            (entry) => DropdownMenuItem<String>(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        onChanged: _isLoading
            ? null
            : (val) => setState(() => _selectedSpecialtyKey = val),
      ),
    );
  }

  Widget _buildTextField(String hint, IconData icon, {int maxLines = 1, TextEditingController? controller, TextInputType? keyboardType}) {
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
        style: const TextStyle(fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
        decoration: InputDecoration(
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 16, right: 12, bottom: maxLines == 1 ? 0 : 48),
            child: Icon(icon, color: AppTheme.primaryGreen.withValues(alpha: 0.8), size: 22),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 48),
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.textSecondary.withValues(alpha: 0.6), fontWeight: FontWeight.normal),
          border: InputBorder.none,
          contentPadding: EdgeInsets.only(left: 0, right: 16, top: maxLines == 1 ? 20 : 16, bottom: maxLines == 1 ? 20 : 16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formBody = SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Premium Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppTheme.promoGradientStart,
                      AppTheme.promoGradientEnd,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.promoGradientEnd.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.person_add_alt_1,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEditing ? 'Edit Doctor' : 'Add New Doctor',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryGreen,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      _isEditing
                          ? 'Update physician profile details.'
                          : 'Enter details to register a new physician.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.embedded)
                IconButton(
                  icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                  tooltip: 'Close',
                  onPressed: _isLoading ? null : _closeForm,
                ),
            ],
          ),
              const SizedBox(height: 24),
              
              // Profile Picture Upload
              Center(
                child: Stack(
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.3), width: 2),
                        boxShadow: const [
                          BoxShadow(color: AppTheme.shadowInsetDark, offset: Offset(2, 2), blurRadius: 6),
                        ],
                        image: selectedImageBytes != null
                            ? DecorationImage(
                                image: MemoryImage(selectedImageBytes!),
                                fit: BoxFit.cover,
                              )
                            : (widget.existingDoctor?.imageUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(
                                      '${ApiClient.baseUrl}${widget.existingDoctor!.imageUrl!}',
                                    ),
                                    fit: BoxFit.cover,
                                  )
                                : null),
                      ),
                      child: (selectedImageBytes == null &&
                              widget.existingDoctor?.imageUrl == null)
                          ? Icon(Icons.person, size: 50, color: AppTheme.textSecondary.withValues(alpha: 0.3))
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: InkWell(
                        onTap: () async {
                          final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                          if (image != null) {
                            final bytes = await image.readAsBytes();
                            setState(() {
                              selectedImageBytes = bytes;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.accentGreen,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // Fields
              _buildTextField('Doctor Name', Icons.person, controller: nameController),
              const SizedBox(height: 16),
              _buildSpecialtyDropdown(),
              const SizedBox(height: 16),
              _buildTextField(
                'Qualification (e.g. MBBS, MD)',
                Icons.school_outlined,
                controller: qualificationController,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                'Hospital Information (e.g. Apollo Hospital)',
                Icons.apartment,
                maxLines: 2,
                controller: hospitalController,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildTextField('Experience', Icons.work_history, controller: experienceController)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField('Fee (₹)', Icons.currency_rupee, controller: feeController, keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 16),
              _buildTextField('About Doctor', Icons.info_outline, maxLines: 3, controller: aboutController),
              
              const SizedBox(height: 32),
              
              // Action Buttons
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: _isLoading ? null : _closeForm,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        elevation: 8,
                        shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _isLoading ? null : () async {
                        final name = nameController.text.trim();
                        if (name.isEmpty) return; // Basic validation
                        
                        setState(() => _isLoading = true);
                        try {
                          if (_isEditing) {
                            final updatedDoc = widget.existingDoctor!.copyWith(
                              name: name,
                              specialtyKey:
                                  _selectedSpecialtyKey ?? 'GENERAL_PHYSICIAN',
                              experience: experienceController.text.trim(),
                              fee: double.tryParse(feeController.text.trim()) ?? 0.0,
                              about: aboutController.text.trim(),
                              profilePicture: selectedImageBytes,
                            );
                            await ref.read(doctorProvider.notifier).updateDoctor(updatedDoc);
                          } else {
                            final newDoc = Doctor(
                              id: '', // Will be generated by notifier if empty
                              name: name,
                              specialtyKey:
                                  _selectedSpecialtyKey ?? 'GENERAL_PHYSICIAN',
                              experience: experienceController.text.trim(),
                              fee: double.tryParse(feeController.text.trim()) ?? 0.0,
                              about: aboutController.text.trim(),
                              profilePicture: selectedImageBytes,
                            );
                            await ref.read(doctorProvider.notifier).addDoctor(newDoc);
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
                          : Text(_isEditing ? 'Save Changes' : 'Save Doctor', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    if (widget.embedded) {
      return Container(
        height: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.6),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.shadowDark.withValues(alpha: 0.45),
              offset: const Offset(4, 4),
              blurRadius: 16,
            ),
            const BoxShadow(
              color: Colors.white,
              offset: Offset(-4, -4),
              blurRadius: 16,
            ),
          ],
        ),
        child: formBody,
      );
    }

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      elevation: 20,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450),
        padding: const EdgeInsets.all(24),
        child: formBody,
      ),
    );
  }
}
