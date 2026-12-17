import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/testimonial.dart';
import '../../../providers/testimonial_provider.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/responsive_split_pane.dart';

class TestimonialFormDialog extends ConsumerStatefulWidget {
  final Testimonial? existing;
  final bool embedded;
  final VoidCallback? onClose;

  const TestimonialFormDialog({
    super.key,
    this.existing,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<TestimonialFormDialog> createState() =>
      _TestimonialFormDialogState();
}

class _TestimonialFormDialogState extends ConsumerState<TestimonialFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _authorController;
  late final TextEditingController _roleController;
  late final TextEditingController _messageController;
  late int _rating;
  late bool _isActive;
  Uint8List? _selectedImageBytes;
  bool _isLoading = false;
  bool _isDeleting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _authorController = TextEditingController();
    _roleController = TextEditingController();
    _messageController = TextEditingController();
    _loadExisting(widget.existing);
  }

  @override
  void didUpdateWidget(covariant TestimonialFormDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existing?.id != widget.existing?.id) {
      _loadExisting(widget.existing);
    }
  }

  void _loadExisting(Testimonial? existing) {
    _authorController.text = existing?.authorName ?? '';
    _roleController.text = existing?.roleOrTitle ?? '';
    _messageController.text = existing?.message ?? '';
    _rating = existing?.rating ?? 5;
    _isActive = existing?.isActive ?? true;
    _selectedImageBytes = null;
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
        title: const Text('Delete Testimonial?'),
        content: Text('Delete testimonial from "${existing.authorName}"?'),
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
          .read(testimonialProvider.notifier)
          .deleteTestimonial(existing.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Testimonial deleted')),
        );
        _closeForm();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting testimonial: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  void dispose() {
    _authorController.dispose();
    _roleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) {
      setState(() => _selectedImageBytes = bytes);
    }
  }

  String? _resolveImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final notifier = ref.read(testimonialProvider.notifier);
      final authorName = _authorController.text.trim();
      final roleOrTitle = _roleController.text.trim();
      final message = _messageController.text.trim();

      if (_isEditing) {
        await notifier.updateTestimonial(
          widget.existing!.id,
          {
            'author_name': authorName,
            'role_or_title': roleOrTitle.isEmpty ? null : roleOrTitle,
            'message': message,
            'rating': _rating,
            'is_active': _isActive,
          },
          imageBytes: _selectedImageBytes,
        );
      } else {
        await notifier.addTestimonial(
          Testimonial(
            authorName: authorName,
            roleOrTitle: roleOrTitle.isEmpty ? null : roleOrTitle,
            message: message,
            rating: _rating,
            isActive: _isActive,
            imageBytes: _selectedImageBytes,
          ),
        );
      }

      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving testimonial: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingImageUrl = _resolveImageUrl(widget.existing?.imageUrl);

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
                  _isEditing ? 'Edit Testimonial' : 'Add Testimonial',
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
                  onPressed: (_isLoading || _isDeleting) ? null : _closeForm,
                ),
            ],
          ),
          const SizedBox(height: 16),
                Center(
                  child: GestureDetector(
                    onTap: _isLoading ? null : _pickImage,
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor:
                          AppTheme.primaryGreen.withValues(alpha: 0.1),
                      backgroundImage: _selectedImageBytes != null
                          ? MemoryImage(_selectedImageBytes!)
                          : (existingImageUrl != null
                              ? NetworkImage(existingImageUrl) as ImageProvider
                              : null),
                      child: (_selectedImageBytes == null &&
                              existingImageUrl == null)
                          ? const Icon(
                              Icons.add_a_photo,
                              color: AppTheme.primaryGreen,
                              size: 28,
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _isLoading ? null : _pickImage,
                    child: const Text('Upload Photo'),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _authorController,
                  decoration: const InputDecoration(
                    labelText: 'Author Name *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _roleController,
                  decoration: const InputDecoration(
                    labelText: 'Role / Title (optional)',
                    hintText: 'e.g. Patient, Regular Customer',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _messageController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Testimonial Message *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      'Rating:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 8),
                    ...List.generate(5, (index) {
                      final star = index + 1;
                      return IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          star <= _rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => setState(() => _rating = star),
                      );
                    }),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active (visible in app)'),
                  value: _isActive,
                  activeThumbColor: AppTheme.primaryGreen,
                  onChanged: _isLoading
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
                  onPressed: (_isLoading || _isDeleting)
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
                onPressed: (_isLoading || _isDeleting) ? null : _closeForm,
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                onPressed: (_isLoading || _isDeleting) ? null : _submit,
                child: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEditing ? 'Save Changes' : 'Create'),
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
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 720),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(child: formBody),
      ),
    );
  }
}