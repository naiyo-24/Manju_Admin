import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../themes/app_theme.dart';
import 'outdoor_media_widgets.dart';

class OutdoorCategoryFormDialog extends ConsumerStatefulWidget {
  final OutdoorCategory? existing;
  final DisplayScope scope;

  const OutdoorCategoryFormDialog({
    super.key,
    this.existing,
    this.scope = DisplayScope.outdoor,
  });

  @override
  ConsumerState<OutdoorCategoryFormDialog> createState() =>
      _OutdoorCategoryFormDialogState();
}

class _OutdoorCategoryFormDialogState
    extends ConsumerState<OutdoorCategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleBn;
  late final TextEditingController _titleEn;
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
    _titleBn = TextEditingController(text: e?.title ?? '');
    _titleEn = TextEditingController(text: e?.titleEn ?? '');
    _sortOrder = TextEditingController(text: (e?.sortOrder ?? 0).toString());
    _isActive = e?.isActive ?? true;
  }

  @override
  void dispose() {
    _titleBn.dispose();
    _titleEn.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final en = _titleEn.text.trim();
      final category = OutdoorCategory(
        id: widget.existing?.id ?? '',
        title: _titleBn.text.trim(),
        titleEn: en.isEmpty ? null : en,
        imageUrl: widget.existing?.imageUrl,
        videoUrl: widget.existing?.videoUrl,
        isActive: _isActive,
        sortOrder: int.tryParse(_sortOrder.text.trim()) ?? 0,
        mediaBytes: _mediaBytes,
        mediaFileName: _mediaFileName,
      );

      final notifier = ref.read(outdoorCategoryProvider(widget.scope).notifier);
      if (_isEditing) {
        await notifier.updateCategory(category);
      } else {
        await notifier.addCategory(category);
      }

      if (_alsoAddToOtherScreen) {
        await ref
            .read(outdoorCategoryProvider(widget.scope.other).notifier)
            .syncCategory(category);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving department: $e')),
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
      title: Text(
        _isEditing
            ? 'Edit ${widget.scope.screenTitle} Department'
            : 'Add ${widget.scope.screenTitle} Department',
        style: const TextStyle(
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 440,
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
                  '1. Bengali (বাংলা)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _titleBn,
                  hintLocales: const [
                    Locale('bn', 'BD'),
                    Locale('bn', 'IN'),
                    Locale('bn'),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Department Title (Bengali) *',
                    hintText: 'e.g. হৃদরোগ বিভাগ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 18),
                const Text(
                  '2. English',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _titleEn,
                  hintLocales: const [Locale('en', 'US'), Locale('en')],
                  decoration: const InputDecoration(
                    labelText: 'Department Title (English)',
                    hintText: 'e.g. Cardiology',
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
              : Text(_isEditing ? 'Save Changes' : 'Create Department'),
        ),
      ],
    );
  }
}
