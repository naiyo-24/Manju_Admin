import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../themes/app_theme.dart';
import 'outdoor_media_widgets.dart';

class OutdoorLabTestFormDialog extends ConsumerStatefulWidget {
  final OutdoorLabTest? existing;
  final DisplayScope scope;

  const OutdoorLabTestFormDialog({
    super.key,
    this.existing,
    this.scope = DisplayScope.outdoor,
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
  bool _alsoAddToOtherScreen = false;
  bool _isSaving = false;
  Uint8List? _mediaBytes;
  String? _mediaFileName;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameBn = TextEditingController(text: e?.name ?? '');
    _descBn = TextEditingController(text: e?.description ?? '');
    _nameEn = TextEditingController(text: e?.nameEn ?? '');
    _descEn = TextEditingController(text: e?.descriptionEn ?? '');
    _sortOrder = TextEditingController(text: (e?.sortOrder ?? 0).toString());
    _isActive = e?.isActive ?? true;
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
      if (mounted) Navigator.pop(context);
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
    return AlertDialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        _isEditing
            ? 'Edit ${widget.scope.screenTitle} Lab Test'
            : 'Add ${widget.scope.screenTitle} Lab Test',
        style: const TextStyle(
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    widget.scope == DisplayScope.indoor
                        ? 'Also add to Outdoor Screen'
                        : 'Also add to Indoor Screen',
                  ),
                  subtitle: const Text(
                    'Creates a copy on the other screen as well',
                    style: TextStyle(fontSize: 12),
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
              : Text(_isEditing ? 'Save Changes' : 'Create Test'),
        ),
      ],
    );
  }
}
