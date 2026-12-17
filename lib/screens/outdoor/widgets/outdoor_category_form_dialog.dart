import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../notifiers/outdoor_notifiers.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/responsive_split_pane.dart';
import 'outdoor_media_widgets.dart';

class OutdoorCategoryFormDialog extends ConsumerStatefulWidget {
  final OutdoorCategory? existing;
  final DisplayScope scope;
  final bool embedded;
  final VoidCallback? onClose;

  const OutdoorCategoryFormDialog({
    super.key,
    this.existing,
    this.scope = DisplayScope.outdoor,
    this.embedded = false,
    this.onClose,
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
    _titleBn = TextEditingController();
    _titleEn = TextEditingController();
    _sortOrder = TextEditingController();
    _loadExisting(widget.existing);
  }

  @override
  void didUpdateWidget(covariant OutdoorCategoryFormDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existing?.id != widget.existing?.id ||
        oldWidget.scope != widget.scope) {
      _loadExisting(widget.existing);
    }
  }

  void _loadExisting(OutdoorCategory? e) {
    _titleBn.text = e?.title ?? '';
    _titleEn.text = e?.titleEn ?? '';
    _sortOrder.text = (e?.sortOrder ?? 0).toString();
    _isActive = e?.isActive ?? true;
    _isDeletedOnOther = e != null &&
        OutdoorSyncTracker.isDeletedOnOther(
          widget.scope,
          'category',
          OutdoorSyncTracker.categoryKey(e),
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
        title: const Text('Delete Department?'),
        content: Text('Delete "${existing.titleEn ?? existing.title}"?'),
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
          .read(outdoorCategoryProvider(widget.scope).notifier)
          .deleteCategory(existing.id);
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
      if (mounted) _closeForm();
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
                      ? 'Edit ${widget.scope.screenTitle} Department'
                      : 'Add ${widget.scope.screenTitle} Department',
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
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 720),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(child: formBody),
      ),
    );
  }
}
