import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../models/doctor.dart';
import '../../../models/doctor_department.dart';
import '../../../providers/doctor_department_provider.dart';
import '../../../providers/doctor_provider.dart';
import '../../../services/api_client.dart';
import '../../doctor_departments/widgets/doctor_department_form_dialog.dart';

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
  final _formKey = GlobalKey<FormState>();
  Uint8List? selectedImageBytes;
  final ImagePicker picker = ImagePicker();
  
  final nameController = TextEditingController();
  final hospitalController = TextEditingController();
  final qualificationController = TextEditingController();
  final experienceController = TextEditingController();
  final feeController = TextEditingController();
  final aboutController = TextEditingController();
  List<String> _hospitals = [];
  Set<String> _availableAt = {};
  String? _selectedSpecialtyKey;
  String? _selectedDepartmentId;
  bool _isLoading = false;
  bool _isDeleting = false;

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
      _selectedDepartmentId = existing.departmentId;
      qualificationController.text = existing.qualification;
      _hospitals = List<String>.from(existing.hospitals);
      _availableAt = existing.availableAt
          .map((e) => e.trim().toUpperCase())
          .where((e) => e.isNotEmpty)
          .toSet();
      hospitalController.clear();
      experienceController.text = existing.experience;
      feeController.text = existing.fee.toStringAsFixed(0);
      aboutController.text = existing.about;
      selectedImageBytes = existing.profilePicture;
    } else {
      nameController.clear();
      hospitalController.clear();
      qualificationController.clear();
      _hospitals = [];
      _availableAt = {};
      experienceController.clear();
      feeController.clear();
      aboutController.clear();
      selectedImageBytes = null;
      _selectedSpecialtyKey = 'GENERAL_PHYSICIAN';
      _selectedDepartmentId = null;
    }
  }

  void _addHospital() {
    final value = hospitalController.text.trim();
    if (value.isEmpty) return;
    if (!_hospitals.any((h) => h.toLowerCase() == value.toLowerCase())) {
      setState(() => _hospitals.add(value));
    }
    hospitalController.clear();
  }

  Future<void> _confirmAndDelete() async {
    final existing = widget.existingDoctor;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Doctor?',
          style: TextStyle(color: AppTheme.primaryGreen),
        ),
        content: const Text(
          'Are you sure you want to delete this doctor? This action cannot be undone.',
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
      await ref.read(doctorProvider.notifier).deleteDoctor(existing.id);
      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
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
    final deptAsync = ref.watch(doctorDepartmentProvider);
    final departments = deptAsync.value ?? const <DoctorDepartment>[];

    // Pre-select by departmentId first, then fall back to matching specialtyKey.
    String? effectiveDeptId = _selectedDepartmentId;
    if ((effectiveDeptId == null ||
            !departments.any((d) => d.id == effectiveDeptId)) &&
        _selectedSpecialtyKey != null &&
        _selectedSpecialtyKey!.isNotEmpty) {
      effectiveDeptId = departments
          .where(
            (d) =>
                d.key.toUpperCase() == _selectedSpecialtyKey!.toUpperCase(),
          )
          .firstOrNull
          ?.id;
    }
    if (effectiveDeptId != null &&
        !departments.any((d) => d.id == effectiveDeptId)) {
      effectiveDeptId = null;
    }

    if (!deptAsync.isLoading && departments.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppTheme.pricePink.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: AppTheme.pricePink, size: 20),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'No departments found. Please add a department first.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: (_isLoading || _isDeleting)
                  ? null
                  : () async {
                      final beforeIds = departments.map((d) => d.id).toSet();
                      await showDialog<void>(
                        context: context,
                        builder: (_) => const DoctorDepartmentFormDialog(),
                      );
                      if (!mounted) return;
                      final after =
                          ref.read(doctorDepartmentProvider).value ?? const [];
                      final added = after
                          .where((d) => !beforeIds.contains(d.id))
                          .firstOrNull;
                      if (added != null) {
                        setState(() {
                          _selectedDepartmentId = added.id;
                          _selectedSpecialtyKey = added.key;
                        });
                      }
                    },
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Department'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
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
            initialValue: effectiveDeptId,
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
              hintText: deptAsync.isLoading
                  ? 'Loading departments...'
                  : 'Select Department',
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
            items: departments
                .map(
                  (dept) => DropdownMenuItem<String>(
                    value: dept.id,
                    child: Row(
                      children: [
                        Icon(dept.icon, size: 18, color: AppTheme.primaryGreen),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            dept.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (_isLoading || _isDeleting)
                ? null
                : (val) {
                    final selected =
                        departments.where((d) => d.id == val).firstOrNull;
                    setState(() {
                      _selectedDepartmentId = val;
                      if (selected != null) {
                        _selectedSpecialtyKey = selected.key;
                      }
                    });
                  },
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Please select a department'
                : null,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: (_isLoading || _isDeleting)
                ? null
                : () async {
                    final beforeIds = departments.map((d) => d.id).toSet();
                    await showDialog<void>(
                      context: context,
                      builder: (_) => const DoctorDepartmentFormDialog(),
                    );
                    if (!mounted) return;
                    final after =
                        ref.read(doctorDepartmentProvider).value ?? const [];
                    final added = after
                        .where((d) => !beforeIds.contains(d.id))
                        .firstOrNull;
                    if (added != null) {
                      setState(() {
                        _selectedDepartmentId = added.id;
                        _selectedSpecialtyKey = added.key;
                      });
                    }
                  },
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'Add New Department',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String hint,
    IconData icon, {
    int maxLines = 1,
    TextEditingController? controller,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffixIcon,
    ValueChanged<String>? onSubmitted,
  }) {
    final isMultiline = maxLines > 1;
    final iconWidget = Icon(
      icon,
      color: AppTheme.primaryGreen.withValues(alpha: 0.8),
      size: 22,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: AppTheme.shadowInsetDark, offset: Offset(3, 3), blurRadius: 6, spreadRadius: -2),
          BoxShadow(color: Colors.white, offset: Offset(-3, -3), blurRadius: 6, spreadRadius: 1),
        ],
      ),
      child: isMultiline
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 16, right: 12),
                  child: iconWidget,
                ),
                Expanded(
                  child: TextFormField(
                    controller: controller,
                    maxLines: maxLines,
                    keyboardType: keyboardType,
                    validator: validator,
                    onFieldSubmitted: onSubmitted,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                    decoration: InputDecoration(
                      suffixIcon: suffixIcon,
                      hintText: hint,
                      hintStyle: TextStyle(
                        color: AppTheme.textSecondary.withValues(alpha: 0.6),
                        fontWeight: FontWeight.normal,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                    ),
                  ),
                ),
              ],
            )
          : TextFormField(
              controller: controller,
              maxLines: maxLines,
              keyboardType: keyboardType,
              validator: validator,
              onFieldSubmitted: onSubmitted,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
              decoration: InputDecoration(
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 12),
                  child: iconWidget,
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 48),
                suffixIcon: suffixIcon,
                hintText: hint,
                hintStyle: TextStyle(
                  color: AppTheme.textSecondary.withValues(alpha: 0.6),
                  fontWeight: FontWeight.normal,
                ),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formBody = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(8, 8, 8, widget.embedded ? 84 : 8),
      child: Form(
        key: _formKey,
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
              _buildTextField(
                'Doctor Name',
                Icons.person,
                controller: nameController,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Doctor name is required' : null,
              ),
              const SizedBox(height: 16),
              _buildSpecialtyDropdown(),
              const SizedBox(height: 16),
              _buildTextField(
                'Qualification (e.g. MBBS, MD)',
                Icons.school_outlined,
                controller: qualificationController,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Qualification is required' : null,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildTextField(
                      'Hospital Information (e.g. Apollo Hospital)',
                      Icons.apartment,
                      controller: hospitalController,
                      onSubmitted: (_) => _addHospital(),
                      validator: (v) => (_hospitals.isEmpty &&
                              (v == null || v.trim().isEmpty))
                          ? 'Add at least one hospital'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: (_isLoading || _isDeleting) ? null : _addHospital,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add'),
                    ),
                  ),
                ],
              ),
              if (_hospitals.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _hospitals
                      .map(
                        (h) => Chip(
                          label: Text(
                            h,
                            style: const TextStyle(
                              color: AppTheme.primaryGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          backgroundColor:
                              AppTheme.accentGreen.withValues(alpha: 0.16),
                          deleteIconColor: AppTheme.pricePink,
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                            ),
                          ),
                          onDeleted: (_isLoading || _isDeleting)
                              ? null
                              : () => setState(() => _hospitals.remove(h)),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildTextField(
                      'Experience',
                      Icons.work_history,
                      controller: experienceController,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Experience is required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      'Fee (₹)',
                      Icons.currency_rupee,
                      controller: feeController,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Fee is required';
                        }
                        final parsed = double.tryParse(v.trim());
                        if (parsed == null || parsed < 0) {
                          return 'Enter a valid fee';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildTextField(
                'About Doctor',
                Icons.info_outline,
                maxLines: 3,
                controller: aboutController,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'About doctor is required' : null,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 20,
                          color: AppTheme.primaryGreen.withValues(alpha: 0.85),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Doctor Available',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppTheme.primaryGreen,
                      title: const Text(
                        'Ratanpur',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      value: _availableAt.contains('RATANPUR'),
                      onChanged: (_isLoading || _isDeleting)
                          ? null
                          : (checked) => setState(() {
                                if (checked == true) {
                                  _availableAt.add('RATANPUR');
                                } else {
                                  _availableAt.remove('RATANPUR');
                                }
                              }),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppTheme.primaryGreen,
                      title: const Text(
                        'Beraberi',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      value: _availableAt.contains('BERABERI'),
                      onChanged: (_isLoading || _isDeleting)
                          ? null
                          : (checked) => setState(() {
                                if (checked == true) {
                                  _availableAt.add('BERABERI');
                                } else {
                                  _availableAt.remove('BERABERI');
                                }
                              }),
                    ),
                  ],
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
                      onPressed: (_isLoading || _isDeleting) ? null : () async {
                        if (!_formKey.currentState!.validate()) return;
                        final pendingHospital = hospitalController.text.trim();
                        if (pendingHospital.isNotEmpty &&
                            !_hospitals.any((h) =>
                                h.toLowerCase() ==
                                pendingHospital.toLowerCase())) {
                          _hospitals.add(pendingHospital);
                          hospitalController.clear();
                        }
                        final name = nameController.text.trim();

                        setState(() => _isLoading = true);
                        try {
                          final depts =
                              ref.read(doctorDepartmentProvider).value ??
                                  const <DoctorDepartment>[];
                          final selectedDept = depts
                                  .where((d) => d.id == _selectedDepartmentId)
                                  .firstOrNull ??
                              depts
                                  .where(
                                    (d) =>
                                        d.key.toUpperCase() ==
                                        (_selectedSpecialtyKey ?? '')
                                            .toUpperCase(),
                                  )
                                  .firstOrNull;
                          if (_isEditing) {
                            final updatedDoc = widget.existingDoctor!.copyWith(
                              name: name,
                              specialtyKey: selectedDept?.key ??
                                  _selectedSpecialtyKey ??
                                  'GENERAL_PHYSICIAN',
                              departmentId: selectedDept?.id ??
                                  _selectedDepartmentId,
                              department: selectedDept,
                              qualification: qualificationController.text.trim(),
                              hospitals: List<String>.from(_hospitals),
                              availableAt: _availableAt.toList(),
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
                              specialtyKey: selectedDept?.key ??
                                  _selectedSpecialtyKey ??
                                  'GENERAL_PHYSICIAN',
                              departmentId: selectedDept?.id ??
                                  _selectedDepartmentId,
                              department: selectedDept,
                              qualification: qualificationController.text.trim(),
                              hospitals: List<String>.from(_hospitals),
                              availableAt: _availableAt.toList(),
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
