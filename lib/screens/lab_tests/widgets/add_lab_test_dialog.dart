import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import '../../../models/lab_test.dart';
import '../../../providers/lab_test_provider.dart';
import '../../../widgets/responsive_split_pane.dart';

class AddLabTestDialog extends ConsumerStatefulWidget {
  final bool isPackage;
  final LabTest? existingTest;
  final bool embedded;
  final VoidCallback? onClose;
  
  const AddLabTestDialog({
    super.key,
    required this.isPackage,
    this.existingTest,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<AddLabTestDialog> createState() => _AddLabTestDialogState();
}

class _AddLabTestDialogState extends ConsumerState<AddLabTestDialog> {
  final _formKey = GlobalKey<FormState>();
  
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _turnaroundController = TextEditingController();
  
  final List<String> _includes = [];
  final _includeItemController = TextEditingController();
  
  bool _isSubmitting = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _syncFromTest(widget.existingTest);
  }

  @override
  void didUpdateWidget(covariant AddLabTestDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existingTest?.id != widget.existingTest?.id) {
      _syncFromTest(widget.existingTest);
    }
  }

  void _syncFromTest(LabTest? existing) {
    _includes.clear();
    _includeItemController.clear();
    if (existing != null) {
      _titleController.text = existing.title;
      _priceController.text = existing.price.toString();
      _turnaroundController.text = existing.turnaroundTime;
      _includes.addAll(existing.includes);
    } else {
      _titleController.clear();
      _priceController.clear();
      _turnaroundController.clear();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _turnaroundController.dispose();
    _includeItemController.dispose();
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
    final existing = widget.existingTest;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Lab Test',
          style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
        ),
        content: Text('Delete "${existing.title}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);
    try {
      await ref.read(labTestProvider.notifier).deleteLabTest(existing.id);
      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _addIncludeItem() {
    final text = _includeItemController.text.trim();
    if (text.isNotEmpty && !_includes.contains(text)) {
      setState(() {
        _includes.add(text);
        _includeItemController.clear();
      });
    }
  }

  void _removeIncludeItem(String item) {
    setState(() {
      _includes.remove(item);
    });
  }

  Widget _buildTextField(String hint, IconData icon, {
    TextEditingController? controller, 
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: AppTheme.shadowInsetDark, offset: Offset(3, 3), blurRadius: 6, spreadRadius: -2),
          BoxShadow(color: Colors.white, offset: Offset(-3, -3), blurRadius: 6, spreadRadius: 1),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        style: const TextStyle(fontWeight: FontWeight.w500, color: AppTheme.textPrimary),
        decoration: InputDecoration(
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 16, right: 12),
            child: Icon(icon, color: AppTheme.primaryGreen.withValues(alpha: 0.8), size: 22),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 48),
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.textSecondary.withValues(alpha: 0.6), fontWeight: FontWeight.normal),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.only(left: 0, right: 16, top: 20, bottom: 20),
        ),
      ),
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
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: widget.isPackage 
                          ? [AppTheme.promoGradientStart, AppTheme.promoGradientEnd]
                          : [AppTheme.accentGreen, AppTheme.primaryGreen],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: AppTheme.primaryGreen.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Icon(widget.isPackage ? Icons.medical_services : Icons.science, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.existingTest != null
                              ? (widget.isPackage ? 'Edit Test Package' : 'Edit Single Test')
                              : (widget.isPackage ? 'Add Test Package' : 'Add Single Test'),
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.primaryGreen, letterSpacing: -0.5),
                        ),
                        Text(
                          widget.existingTest != null
                              ? 'Modify the details of your lab test.'
                              : (widget.isPackage ? 'Create a bundle of multiple lab tests.' : 'Add a new individual lab test.'),
                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (widget.embedded)
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                      tooltip: 'Close',
                      onPressed: (_isSubmitting || _isDeleting) ? null : _closeForm,
                    ),
                ],
              ),
              const SizedBox(height: 24),
              
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(8),
                  children: [
                    _buildTextField(
                      widget.isPackage ? 'Package Title' : 'Test Title', 
                      Icons.title,
                      controller: _titleController,
                      validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            'Price (₹)', 
                            Icons.currency_rupee,
                            controller: _priceController,
                            keyboardType: TextInputType.number,
                            validator: (val) => val == null || val.isEmpty || double.tryParse(val) == null ? 'Invalid price' : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            'Turnaround (e.g. 24h)', 
                            Icons.timer,
                            controller: _turnaroundController,
                            validator: (val) => val == null || val.isEmpty ? 'Required' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    const Text('Includes (Sub-tests)', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                    const SizedBox(height: 8),
                    
                    // Dynamic List Input
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _includeItemController,
                            decoration: InputDecoration(
                              hintText: 'Enter test name (e.g. RBC)',
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onSubmitted: (_) => _addIncludeItem(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add_circle, color: AppTheme.primaryGreen),
                          onPressed: _addIncludeItem,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    if (_includes.isEmpty)
                      const Text('No items added.', style: TextStyle(color: Colors.red, fontStyle: FontStyle.italic))
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _includes.map((item) => Chip(
                          label: Text(item),
                          deleteIcon: const Icon(Icons.cancel, size: 18),
                          onDeleted: () => _removeIncludeItem(item),
                          backgroundColor: AppTheme.accentGreen.withValues(alpha: 0.2),
                        )).toList(),
                      ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Action Buttons
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (widget.existingTest != null)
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
                          (_isSubmitting || _isDeleting) ? null : _confirmAndDelete,
                      icon: _isDeleting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline, size: 18),
                      label: const Text(
                        'Delete',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  TextButton(
                    onPressed: (_isSubmitting || _isDeleting) ? null : _closeForm,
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
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                      elevation: 8,
                      shadowColor: AppTheme.primaryGreen.withValues(alpha: 0.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: (_isSubmitting || _isDeleting) ? null : () async {
                      if (_formKey.currentState!.validate()) {
                        if (_includes.isEmpty) {
                          showErrorSnackBar(
                            context,
                            'Please add at least one included test.',
                          );
                          return;
                        }
                        
                        setState(() => _isSubmitting = true);
                        try {
                          final test = LabTest(
                            id: widget.existingTest?.id ?? '',
                            type: widget.existingTest?.type ?? (widget.isPackage ? 'PACKAGE' : 'SINGLE_TEST'),
                            title: _titleController.text.trim(),
                            price: double.parse(_priceController.text.trim()),
                            turnaroundTime: _turnaroundController.text.trim(),
                            includes: _includes,
                          );
                          
                          if (widget.existingTest != null) {
                            await ref.read(labTestProvider.notifier).updateLabTest(test);
                          } else {
                            await ref.read(labTestProvider.notifier).addLabTest(test);
                          }
                          
                          if (context.mounted) _closeForm();
                        } catch (e) {
                          if (context.mounted) showErrorSnackBar(context, e);
                        } finally {
                          if (context.mounted) setState(() => _isSubmitting = false);
                        }
                      }
                    },
                    child: _isSubmitting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(widget.existingTest != null ? 'Update Catalog' : 'Save to Catalog', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
              if (widget.embedded) const SizedBox(height: 64),
            ],
          ),
        );

    if (widget.embedded) {
      return EmbeddedPanelContainer(child: formBody);
    }

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
      ),
      elevation: 20,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 750),
        padding: const EdgeInsets.all(24),
        child: formBody,
      ),
    );
  }
}
