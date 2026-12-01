import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/testimonial.dart';
import '../../../providers/testimonial_provider.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';

class TestimonialFormDialog extends ConsumerStatefulWidget {
  final Testimonial? existing;

  const TestimonialFormDialog({super.key, this.existing});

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

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _authorController =
        TextEditingController(text: widget.existing?.authorName ?? '');
    _roleController =
        TextEditingController(text: widget.existing?.roleOrTitle ?? '');
    _messageController =
        TextEditingController(text: widget.existing?.message ?? '');
    _rating = widget.existing?.rating ?? 5;
    _isActive = widget.existing?.isActive ?? true;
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

      if (mounted) Navigator.pop(context);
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

    return AlertDialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        _isEditing ? 'Edit Testimonial' : 'Add Testimonial',
        style: const TextStyle(
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: _isLoading ? null : _submit,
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
    );
  }
}