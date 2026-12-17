import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../notifiers/outdoor_notifiers.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/responsive_split_pane.dart';
import 'outdoor_media_widgets.dart';

class OutdoorLabTestFormDialog extends ConsumerStatefulWidget {
  final OutdoorLabTest? existing;
  final DisplayScope scope;
  final bool embedded;
  final VoidCallback? onClose;

  const OutdoorLabTestFormDialog({
    super.key,
    this.existing,
    this.scope = DisplayScope.outdoor,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<OutdoorLabTestFormDialog> createState() =>
      _OutdoorLabTestFormDialogState();
}

class _OutdoorLabTestFormDialogState
    extends ConsumerState<OutdoorLabTestFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameBn;
  late final TextEditingController _descBn;
  late final TextEditingController _nameEn;
  late final TextEditingController _descEn;
  late final TextEditingController _sortOrder;
  late bool _isActive;
  bool _alsoAddToOtherScreen = true;
  bool _isDeletedOnOther = false;
  bool _isSaving = false;
  bool _isDeleting = false;
  Uint8List? _mediaBytes;
  String? _mediaFileName;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameBn = TextEditingController();
    _descBn = TextEditingController();
    _nameEn = TextEditingController();
    _descEn = TextEditingController();
    _sortOrder = TextEditingController();
    _loadExisting(widget.existing);
  }

  @override
  void didUpdateWidget(covariant OutdoorLabTestFormDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existing?.id != widget.existing?.id ||
        oldWidget.scope != widget.scope) {
      _loadExisting(widget.existing);
    }
  }

  void _loadExisting(OutdoorLabTest? e) {
    _nameBn.text = e?.name ?? '';
    _descBn.text = e?.description ?? '';
    _nameEn.text = e?.nameEn ?? '';
    _descEn.text = e?.descriptionEn ?? '';
    _sortOrder.text = (e?.sortOrder ?? 0).toString();
    _isActive = e?.isActive ?? true;
    _isDeletedOnOther = e != null &&
        OutdoorSyncTracker.isDeletedOnOther(
          widget.scope,
          'lab_test',
          OutdoorSyncTracker.labTestKey(e),
        );
    _alsoAddToOtherScreen = !_isDeletedOnOther;
    _mediaBytes = null;
    _mediaFileName = null;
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
        title: const Text('Delete Lab Test?'),
        content: Text('Delete "${existing.nameEn}"?'),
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
          .read(outdoorLabTestProvider(widget.scope).notifier)
          .deleteLabTest(existing.id);
      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  void dispose() {
    _nameBn.dispose();
    _descBn.dispose();
    _nameEn.dispose();
    _descEn.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  String? _opt(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final test = OutdoorLabTest(
        id: widget.existing?.id ?? '',
        name: _nameBn.text.trim(),
        description: _opt(_descBn),
        nameEn: _nameEn.text.trim(),
        descriptionEn: _opt(_descEn),
        imageUrl: widget.existing?.imageUrl,
        videoUrl: widget.existing?.videoUrl,
        isActive: _isActive,
        sortOrder: int.tryParse(_sortOrder.text.trim()) ?? 0,
        mediaBytes: _mediaBytes,
        mediaFileName: _mediaFileName,
      );

      final notifier = ref.read(outdoorLabTestProvider(widget.scope).notifier);
      if (_isEditing) {
        await notifier.updateLabTest(test);
      } else {
        await notifier.addLabTest(test);
      }

      if (_alsoAddToOtherScreen) {
        await ref
            .read(outdoorLabTestProvider(widget.scope.other).notifier)
            .syncLabTest(test);
      }
      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving lab test: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  static const List<Locale> _bengaliHintLocales = [
    Locale('bn', 'BD'),
    Locale('bn', 'IN'),
    Locale('bn'),
  ];
  static const List<Locale> _englishHintLocales = [
    Locale('en', 'US'),
    Locale('en'),
  ];

  Widget _bengaliField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool requiredField = false,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      hintLocales: _bengaliHintLocales,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
      validator: requiredField
          ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final formBody = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isEditing
                      ? 'Edit ${widget.scope.screenTitle} Lab Test'
                      : 'Add ${widget.scope.screenTitle} Lab Test',
                  style: const TextStyle(
                    fontSize: 20,
                    color: AppTheme.primaryGreen,
                    fontWeight: FontWeight.bold,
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
          const SizedBox(height: 16),
                const Text(
                  'Media (Image or Video)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 10),
                OutdoorMediaPickerField(
                  localBytes: _mediaBytes,
                  localFileName: _mediaFileName,
                  existingImageUrl: widget.existing?.imageUrl,
                  existingVideoUrl: widget.existing?.videoUrl,
                  disabled: _isSaving,
                  onPicked: (bytes, name) => setState(() {
                    _mediaBytes = bytes;
                    _mediaFileName = name;
                  }),
                ),
                const SizedBox(height: 18),
                const Text(
                  '1. Bengali (বাংলা) Details',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 10),
                _bengaliField(
                  controller: _nameBn,
                  label: 'Test Name (Bengali) *',
                  hint: 'e.g. সম্পূর্ণ রক্ত পরীক্ষা (সিবিসি)',
                  requiredField: true,
                ),
                const SizedBox(height: 12),
                _bengaliField(
                  controller: _descBn,
                  label: 'Description (Bengali)',
                  hint: 'e.g. হিমোগ্লোবিন, ডব্লিউবিসি এবং প্লেটলেট গণনা',
                  maxLines: 2,
                ),
                const SizedBox(height: 18),
                const Text(
                  '2. English Details',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _nameEn,
                  hintLocales: _englishHintLocales,
                  decoration: const InputDecoration(
                    labelText: 'Test Name (English) *',
                    hintText: 'e.g. Complete Blood Count (CBC)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descEn,
                  maxLines: 2,
                  hintLocales: _englishHintLocales,
                  decoration: const InputDecoration(
                    labelText: 'Description (English)',
                    hintText: 'e.g. Measures hemoglobin, WBC, and platelets',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  '3. Display Settings',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _sortOrder,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Sort Order',
                    hintText: 'e.g. 0 (lower appears first)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return null;
                    final n = int.tryParse(t);
                    if (n == null || n < 0) return 'Enter a valid non-negative integer';
                    return null;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    widget.scope == DisplayScope.indoor
                        ? 'Also add to Outdoor Screen'
                        : 'Also add to Indoor Screen',
                  ),
                  subtitle: Text(
                    _isDeletedOnOther
                        ? 'Turned off because it was deleted on ${widget.scope.other.screenTitle} (toggle to re-add)'
                        : 'Creates a copy on the other screen as well',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: _alsoAddToOtherScreen,
                  activeThumbColor: AppTheme.primaryGreen,
                  onChanged: _isSaving
                      ? null
                      : (v) => setState(() => _alsoAddToOtherScreen = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active (visible on display)'),
                  value: _isActive,
                  activeThumbColor: AppTheme.primaryGreen,
                  onChanged: _isSaving
                      ? null
                      : (v) => setState(() => _isActive = v),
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
                    : Text(_isEditing ? 'Save Changes' : 'Create Test'),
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
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 740),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(child: formBody),
      ),
    );
  }
}
