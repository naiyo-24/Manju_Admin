import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/doctor_department.dart';
import '../../../providers/doctor_department_provider.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../widgets/responsive_split_pane.dart';

class DoctorDepartmentFormDialog extends ConsumerStatefulWidget {
  final DoctorDepartment? existing;
  final bool embedded;
  final VoidCallback? onClose;

  const DoctorDepartmentFormDialog({
    super.key,
    this.existing,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<DoctorDepartmentFormDialog> createState() =>
      _DoctorDepartmentFormDialogState();
}

class _DoctorDepartmentFormDialogState
    extends ConsumerState<DoctorDepartmentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _sortOrderController;
  late String _selectedIconKey;
  bool _isActive = true;
  bool _isSaving = false;
  bool _isDeleting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _sortOrderController = TextEditingController();
    _loadExisting(widget.existing);
  }

  @override
  void didUpdateWidget(covariant DoctorDepartmentFormDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existing?.id != widget.existing?.id) {
      _loadExisting(widget.existing);
    }
  }

  void _loadExisting(DoctorDepartment? existing) {
    _nameController.text = existing?.name ?? '';
    _sortOrderController.text = (existing?.sortOrder ?? 0).toString();
    _isActive = existing?.isActive ?? true;
    _selectedIconKey =
        existing?.iconKey ?? DoctorDepartment.iconOptions.first.key;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sortOrderController.dispose();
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
    final existing = widget.existing;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: const Text('Delete Department?'),
        content: Text('Delete "${existing.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.pricePink,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await ref
          .read(doctorDepartmentProvider.notifier)
          .deleteDepartment(existing.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Department deleted')),
        );
        _closeForm();
      }
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final existingList = ref.read(doctorDepartmentProvider).value ?? const [];
    final duplicate = existingList.any(
      (d) =>
          d.name.trim().toLowerCase() == name.toLowerCase() &&
          d.id != widget.existing?.id,
    );
    if (duplicate) {
      showErrorSnackBar(context, 'Department "$name" already exists.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final notifier = ref.read(doctorDepartmentProvider.notifier);
      final sortOrder = int.tryParse(_sortOrderController.text.trim()) ?? 0;
      if (_isEditing) {
        await notifier.updateDepartment(
          widget.existing!.id,
          name: name,
          key: DoctorDepartment.normalizeKey(name),
          iconKey: _selectedIconKey,
          isActive: _isActive,
          sortOrder: sortOrder,
        );
      } else {
        await notifier.addDepartment(
          name: name,
          iconKey: _selectedIconKey,
          isActive: _isActive,
          sortOrder: sortOrder,
        );
      }
      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewIcon = DoctorDepartment.iconForKey(_selectedIconKey);
    final previewTitle = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'Department Name';

    final formBody = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(previewIcon, color: AppTheme.primaryGreen, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _isEditing ? 'Edit Dr. Department' : 'Add Dr. Department',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ),
              if (widget.embedded)
                IconButton(
                  icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                  onPressed: (_isSaving || _isDeleting) ? null : _closeForm,
                ),
            ],
          ),
          const SizedBox(height: 18),

          // Live Preview of Mobile App Tile
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppTheme.primaryGreen.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    previewIcon,
                    color: AppTheme.primaryGreen,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mobile App Preview',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        previewTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          TextFormField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Department Name *',
              hintText: 'e.g. Cardiologist (Heart)',
              prefixIcon: Icon(Icons.local_hospital, color: AppTheme.primaryGreen),
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Department name is required' : null,
          ),
          const SizedBox(height: 16),

          DropdownButtonFormField<String>(
            initialValue: _selectedIconKey,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Department Icon *',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
            items: DoctorDepartment.iconOptions
                .map(
                  (opt) => DropdownMenuItem<String>(
                    value: opt.key,
                    child: Row(
                      children: [
                        Icon(opt.icon, color: AppTheme.primaryGreen, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            opt.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (_isSaving || _isDeleting)
                ? null
                : (val) {
                    if (val != null) setState(() => _selectedIconKey = val);
                  },
            validator: (val) =>
                (val == null || val.isEmpty) ? 'Please select an icon' : null,
          ),
          const SizedBox(height: 16),

          TextFormField(
            controller: _sortOrderController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Sort Order',
              hintText: 'e.g. 1 (lower appears first)',
              prefixIcon: Icon(Icons.sort, color: AppTheme.primaryGreen),
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final raw = v?.trim() ?? '';
              if (raw.isEmpty) return null;
              final parsed = int.tryParse(raw);
              if (parsed == null || parsed < 0) {
                return 'Enter a valid non-negative integer';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Active (visible in mobile app)',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            value: _isActive,
            activeThumbColor: AppTheme.primaryGreen,
            onChanged: (_isSaving || _isDeleting)
                ? null
                : (val) => setState(() => _isActive = val),
          ),
          const SizedBox(height: 16),

          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              if (_isEditing)
                OutlinedButton.icon(
                  onPressed: (_isSaving || _isDeleting)
                      ? null
                      : _confirmAndDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.pricePink,
                    side: const BorderSide(color: AppTheme.pricePink),
                  ),
                  icon: _isDeleting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
              TextButton(
                onPressed: (_isSaving || _isDeleting) ? null : _closeForm,
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                onPressed: (_isSaving || _isDeleting) ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEditing ? 'Save Changes' : 'Create Department'),
              ),
            ],
          ),
        ],
      ),
    );

    if (widget.embedded) {
      return EmbeddedPanelContainer(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 84),
          child: formBody,
        ),
      );
    }

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 680),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(child: formBody),
      ),
    );
  }
}
