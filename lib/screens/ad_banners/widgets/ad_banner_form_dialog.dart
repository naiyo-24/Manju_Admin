import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/ad_banner.dart';
import '../../../providers/ad_banner_provider.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../widgets/responsive_split_pane.dart';

class AdBannerFormDialog extends ConsumerStatefulWidget {
  final AdBanner? existing;
  final bool embedded;
  final VoidCallback? onClose;

  const AdBannerFormDialog({
    super.key,
    this.existing,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<AdBannerFormDialog> createState() => _AdBannerFormDialogState();
}

class _AdBannerFormDialogState extends ConsumerState<AdBannerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _titleController;

  bool _isActive = true;
  Uint8List? _selectedImageBytes;
  String? _selectedFileName;
  bool _isSaving = false;
  bool _isDeleting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _loadExisting(widget.existing);
  }

  @override
  void didUpdateWidget(covariant AdBannerFormDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existing?.id != widget.existing?.id) {
      _loadExisting(widget.existing);
    }
  }

  void _loadExisting(AdBanner? existing) {
    _titleController.text = existing?.title ?? '';
    _isActive = existing?.isActive ?? true;
    _selectedImageBytes = null;
    _selectedFileName = null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _closeForm() {
    if (widget.embedded) {
      widget.onClose?.call();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  String? _resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  Future<void> _pickBannerImage() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) {
      setState(() {
        _selectedImageBytes = bytes;
        _selectedFileName = file.name;
      });
    }
  }

  Future<void> _confirmAndDelete() async {
    final existing = widget.existing;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: const Text('Delete Ad Banner?'),
        content: Text('Delete "${existing.title}"?'),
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
      await ref.read(adBannerProvider.notifier).deleteBanner(existing.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ad banner deleted')),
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

    final existingUrl = _resolveImageUrl(widget.existing?.imageUrl);
    if (_selectedImageBytes == null &&
        existingUrl == null &&
        widget.existing?.imageBytes == null) {
      showErrorSnackBar(context, 'Please upload a banner image.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final notifier = ref.read(adBannerProvider.notifier);
      final title = _titleController.text.trim();

      if (_isEditing) {
        final updated = widget.existing!.copyWith(
          title: title,
          isActive: _isActive,
          imageBytes: _selectedImageBytes ?? widget.existing!.imageBytes,
          imageFileName: _selectedFileName ?? widget.existing!.imageFileName,
        );
        await notifier.updateBanner(updated);
      } else {
        await notifier.addBanner(
          AdBanner(
            id: '',
            title: title,
            isActive: _isActive,
            imageBytes: _selectedImageBytes,
            imageFileName: _selectedFileName,
          ),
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
    final existingUrl = _resolveImageUrl(widget.existing?.imageUrl);
    final displayBytes = _selectedImageBytes ?? widget.existing?.imageBytes;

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
                child: const Icon(
                  Icons.campaign_outlined,
                  color: AppTheme.primaryGreen,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _isEditing ? 'Edit Ad Banner' : 'Upload Ad Banner',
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

          // Banner Image Picker & Preview
          InkWell(
            onTap: (_isSaving || _isDeleting) ? null : _pickBannerImage,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 170,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: displayBytes != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(displayBytes, fit: BoxFit.cover),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit, color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  'Change Image',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : (existingUrl != null
                      ? Image.network(
                          existingUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 40,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 44,
                              color: AppTheme.primaryGreen.withValues(alpha: 0.8),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Tap to upload banner image',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Recommended: 16:9 landscape (PNG, JPG, WebP)',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        )),
            ),
          ),
          const SizedBox(height: 16),

          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Banner Title *',
              hintText: 'e.g. Monsoon Health Checkup Offer',
              prefixIcon: Icon(Icons.title, color: AppTheme.primaryGreen),
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Banner title is required' : null,
          ),
          const SizedBox(height: 10),

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Active (show banner in app)',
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
                    : Text(_isEditing ? 'Save Changes' : 'Save Banner'),
              ),
            ],
          ),
        ],
      ),
    );

    if (widget.embedded) {
      return EmbeddedPanelContainer(child: SingleChildScrollView(child: formBody));
    }

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 720),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(child: formBody),
      ),
    );
  }
}
