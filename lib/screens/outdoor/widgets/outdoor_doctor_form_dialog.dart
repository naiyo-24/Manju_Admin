import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';

class OutdoorDoctorFormDialog extends ConsumerStatefulWidget {
  final OutdoorDoctor? existing;
  final bool defaultIsWaiting;

  const OutdoorDoctorFormDialog({
    super.key,
    this.existing,
    this.defaultIsWaiting = true,
  });

  @override
  ConsumerState<OutdoorDoctorFormDialog> createState() =>
      _OutdoorDoctorFormDialogState();
}

class _OutdoorDoctorFormDialogState
    extends ConsumerState<OutdoorDoctorFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  // Bengali fields
  late final TextEditingController _nameBn;
  late final TextEditingController _specialtyBn;
  late final TextEditingController _qualificationsBn;
  late final TextEditingController _expBadgeBn;
  late final TextEditingController _dayBn;
  late final TextEditingController _timeBn;
  late final TextEditingController _addressBn;

  // English fields
  late final TextEditingController _nameEn;
  late final TextEditingController _specialtyEn;
  late final TextEditingController _qualificationsEn;
  late final TextEditingController _expBadgeEn;
  late final TextEditingController _dayEn;
  late final TextEditingController _timeEn;
  late final TextEditingController _addressEn;

  late final TextEditingController _sortOrderController;
  late bool _isActive;
  late bool _isWaiting;
  bool _alsoAddToOtherScreen = false;

  Uint8List? _imageBytes;
  String? _imageName;
  Uint8List? _diseaseImageBytes;
  String? _diseaseImageName;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameBn = TextEditingController(text: e?.name ?? '');
    _specialtyBn = TextEditingController(text: e?.specialty ?? '');
    _qualificationsBn = TextEditingController(
      text: e?.qualifications.join(', ') ?? '',
    );
    _expBadgeBn = TextEditingController(text: e?.experienceBadge ?? '');
    _dayBn = TextEditingController(text: e?.scheduleDay ?? '');
    _timeBn = TextEditingController(text: e?.scheduleTime ?? '');
    _addressBn = TextEditingController(text: e?.address ?? '');

    _nameEn = TextEditingController(text: e?.nameEn ?? '');
    _specialtyEn = TextEditingController(text: e?.specialtyEn ?? '');
    _qualificationsEn = TextEditingController(
      text: e?.qualificationsEn.join(', ') ?? '',
    );
    _expBadgeEn = TextEditingController(text: e?.experienceBadgeEn ?? '');
    _dayEn = TextEditingController(text: e?.scheduleDayEn ?? '');
    _timeEn = TextEditingController(text: e?.scheduleTimeEn ?? '');
    _addressEn = TextEditingController(text: e?.addressEn ?? '');

    _sortOrderController = TextEditingController(
      text: (e?.sortOrder ?? 0).toString(),
    );
    _isActive = e?.isActive ?? true;
    _isWaiting = e?.isWaiting ?? widget.defaultIsWaiting;
  }

  @override
  void dispose() {
    _nameBn.dispose();
    _specialtyBn.dispose();
    _qualificationsBn.dispose();
    _expBadgeBn.dispose();
    _dayBn.dispose();
    _timeBn.dispose();
    _addressBn.dispose();
    _nameEn.dispose();
    _specialtyEn.dispose();
    _qualificationsEn.dispose();
    _expBadgeEn.dispose();
    _dayEn.dispose();
    _timeEn.dispose();
    _addressEn.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  List<String> _splitList(String raw) => raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  String? _opt(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  String? _resolveUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  Future<void> _pickImage({required bool isDisease}) async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      if (isDisease) {
        _diseaseImageBytes = bytes;
        _diseaseImageName = file.name;
      } else {
        _imageBytes = bytes;
        _imageName = file.name;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final doctor = OutdoorDoctor(
        id: widget.existing?.id ?? '',
        name: _nameBn.text.trim(),
        specialty: _specialtyBn.text.trim(),
        qualifications: _splitList(_qualificationsBn.text),
        experienceBadge: _opt(_expBadgeBn),
        scheduleDay: _opt(_dayBn),
        scheduleTime: _opt(_timeBn),
        address: _opt(_addressBn),
        nameEn: _nameEn.text.trim(),
        specialtyEn: _specialtyEn.text.trim(),
        qualificationsEn: _splitList(_qualificationsEn.text),
        experienceBadgeEn: _opt(_expBadgeEn),
        scheduleDayEn: _opt(_dayEn),
        scheduleTimeEn: _opt(_timeEn),
        addressEn: _opt(_addressEn),
        imageUrl: widget.existing?.imageUrl,
        diseaseImageUrl: widget.existing?.diseaseImageUrl,
        isActive: _isActive,
        isWaiting: _isWaiting,
        sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 0,
        imageBytes: _imageBytes,
        imageFileName: _imageName,
        diseaseImageBytes: _diseaseImageBytes,
        diseaseImageFileName: _diseaseImageName,
      );

      final notifier = ref.read(
        outdoorDoctorProvider(widget.defaultIsWaiting).notifier,
      );
      if (_isEditing) {
        await notifier.updateDoctor(doctor);
      } else {
        await notifier.addDoctor(doctor);
      }

      if (_alsoAddToOtherScreen) {
        final otherIsWaiting = !widget.defaultIsWaiting;
        await ref
            .read(outdoorDoctorProvider(otherIsWaiting).notifier)
            .syncDoctor(doctor.copyWith(isWaiting: otherIsWaiting));
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving doctor: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: AppTheme.primaryGreen,
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool requiredField = false,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: requiredField ? '$label *' : label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        validator: requiredField
            ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
            : null,
      ),
    );
  }

  Widget _imagePickerTile({
    required String label,
    required Uint8List? bytes,
    required String? existingUrl,
    required VoidCallback onTap,
  }) {
    final resolved = _resolveUrl(existingUrl);
    return Column(
      children: [
        GestureDetector(
          onTap: _isSaving ? null : onTap,
          child: CircleAvatar(
            radius: 34,
            backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.1),
            backgroundImage: bytes != null
                ? MemoryImage(bytes)
                : (resolved != null
                    ? NetworkImage(resolved) as ImageProvider
                    : null),
            child: (bytes == null && resolved == null)
                ? const Icon(
                    Icons.add_a_photo,
                    color: AppTheme.primaryGreen,
                    size: 24,
                  )
                : null,
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _isSaving ? null : onTap,
          child: Text(label, style: const TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        _isEditing ? 'Edit Outdoor Doctor' : 'Add Outdoor Doctor',
        style: const TextStyle(
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _imagePickerTile(
                      label: 'Doctor Photo',
                      bytes: _imageBytes,
                      existingUrl: widget.existing?.imageUrl,
                      onTap: () => _pickImage(isDisease: false),
                    ),
                    _imagePickerTile(
                      label: 'Disease Image',
                      bytes: _diseaseImageBytes,
                      existingUrl: widget.existing?.diseaseImageUrl,
                      onTap: () => _pickImage(isDisease: true),
                    ),
                  ],
                ),
                _sectionHeader('1. Bengali (বাংলা) Details'),
                _field(_nameBn, 'Name (Bengali)', requiredField: true),
                _field(_specialtyBn, 'Specialty (Bengali)', requiredField: true),
                _field(
                  _qualificationsBn,
                  'Qualifications (Bengali)',
                  hint: 'Comma separated, e.g. এমবিবিএস, এমডি',
                ),
                _field(_expBadgeBn, 'Experience Badge (Bengali)'),
                _field(_dayBn, 'Schedule Day (Bengali)'),
                _field(_timeBn, 'Schedule Time (Bengali)'),
                _field(_addressBn, 'Address (Bengali)', maxLines: 2),

                _sectionHeader('2. English Details'),
                _field(_nameEn, 'Name (English)', requiredField: true),
                _field(
                  _specialtyEn,
                  'Specialty (English)',
                  requiredField: true,
                ),
                _field(
                  _qualificationsEn,
                  'Qualifications (English)',
                  hint: 'Comma separated, e.g. MBBS, MD',
                ),
                _field(_expBadgeEn, 'Experience Badge (English)'),
                _field(_dayEn, 'Schedule Day (English)'),
                _field(_timeEn, 'Schedule Time (English)'),
                _field(_addressEn, 'Address (English)', maxLines: 2),

                _sectionHeader('3. Display Settings'),
                _field(
                  _sortOrderController,
                  'Sort Order',
                  keyboardType: TextInputType.number,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    widget.defaultIsWaiting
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
              : Text(_isEditing ? 'Save Changes' : 'Create Doctor'),
        ),
      ],
    );
  }
}
