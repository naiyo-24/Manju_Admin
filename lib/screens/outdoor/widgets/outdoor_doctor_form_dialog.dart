import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/error_feedback.dart';
import 'outdoor_category_form_dialog.dart';

class OutdoorDoctorFormDialog extends ConsumerStatefulWidget {
  final OutdoorDoctor? existing;
  final DisplayScope scope;

  const OutdoorDoctorFormDialog({
    super.key,
    this.existing,
    this.scope = DisplayScope.outdoor,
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
  late final TextEditingController _qualificationsBn;
  late final TextEditingController _expBadgeBn;
  late final TextEditingController _dayBn;
  late final TextEditingController _timeBn;
  late final TextEditingController _addressBn;

  // English fields
  late final TextEditingController _nameEn;
  late final TextEditingController _qualificationsEn;
  late final TextEditingController _expBadgeEn;
  late final TextEditingController _dayEn;
  late final TextEditingController _timeEn;
  late final TextEditingController _addressEn;

  late final TextEditingController _sortOrderController;
  String? _selectedCategoryId;
  late bool _isActive;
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
    _qualificationsBn = TextEditingController(
      text: e?.qualifications.join(', ') ?? '',
    );
    _expBadgeBn = TextEditingController(text: e?.experienceBadge ?? '');
    _dayBn = TextEditingController(text: e?.scheduleDay ?? '');
    _timeBn = TextEditingController(text: e?.scheduleTime ?? '');
    _addressBn = TextEditingController(text: e?.address ?? '');

    _nameEn = TextEditingController(text: e?.nameEn ?? '');
    _qualificationsEn = TextEditingController(
      text: e?.qualificationsEn.join(', ') ?? '',
    );
    _expBadgeEn = TextEditingController(text: e?.experienceBadgeEn ?? '');
    _dayEn = TextEditingController(text: e?.scheduleDayEn ?? '');
    _timeEn = TextEditingController(text: e?.scheduleTimeEn ?? '');
    _addressEn = TextEditingController(text: e?.addressEn ?? '');

    _selectedCategoryId = e?.categoryId;
    _sortOrderController = TextEditingController(
      text: (e?.sortOrder ?? 0).toString(),
    );
    _isActive = e?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameBn.dispose();
    _qualificationsBn.dispose();
    _expBadgeBn.dispose();
    _dayBn.dispose();
    _timeBn.dispose();
    _addressBn.dispose();
    _nameEn.dispose();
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
        qualifications: _splitList(_qualificationsBn.text),
        experienceBadge: _opt(_expBadgeBn),
        scheduleDay: _opt(_dayBn),
        scheduleTime: _opt(_timeBn),
        address: _opt(_addressBn),
        nameEn: _nameEn.text.trim(),
        qualificationsEn: _splitList(_qualificationsEn.text),
        experienceBadgeEn: _opt(_expBadgeEn),
        scheduleDayEn: _opt(_dayEn),
        scheduleTimeEn: _opt(_timeEn),
        addressEn: _opt(_addressEn),
        categoryId: _selectedCategoryId,
        imageUrl: widget.existing?.imageUrl,
        diseaseImageUrl: widget.existing?.diseaseImageUrl,
        isActive: _isActive,
        sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 0,
        imageBytes: _imageBytes,
        imageFileName: _imageName,
        diseaseImageBytes: _diseaseImageBytes,
        diseaseImageFileName: _diseaseImageName,
      );

      final notifier = ref.read(outdoorDoctorProvider(widget.scope).notifier);
      if (_isEditing) {
        await notifier.updateDoctor(doctor);
      } else {
        await notifier.addDoctor(doctor);
      }

      if (_alsoAddToOtherScreen) {
        await ref
            .read(outdoorDoctorProvider(widget.scope.other).notifier)
            .syncDoctor(doctor, sourceScope: widget.scope);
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

  static const List<Locale> _bengaliHintLocales = [
    Locale('bn', 'BD'),
    Locale('bn', 'IN'),
    Locale('bn'),
  ];
  static const List<Locale> _englishHintLocales = [
    Locale('en', 'US'),
    Locale('en'),
  ];

  Widget _field(
    TextEditingController controller,
    String label, {
    bool requiredField = false,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    bool isBengali = false,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        hintLocales: isBengali ? _bengaliHintLocales : _englishHintLocales,
        decoration: InputDecoration(
          labelText: requiredField ? '$label *' : label,
          hintText: hint,
          border: const OutlineInputBorder(),
          suffixIcon: suffixIcon,
        ),
        validator: requiredField
            ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
            : null,
      ),
    );
  }

  String _toBengaliDigits(String input) {
    const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var out = input;
    for (var i = 0; i < en.length; i++) {
      out = out.replaceAll(en[i], bn[i]);
    }
    return out;
  }

  String _formatTimeEn(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '${h.toString().padLeft(2, '0')}:$m $period';
  }

  String _formatTimeBn(TimeOfDay t) {
    final hour = t.hour;
    final String period;
    if (hour < 4) {
      period = 'রাত';
    } else if (hour < 6) {
      period = 'ভোর';
    } else if (hour < 12) {
      period = 'সকাল';
    } else if (hour < 16) {
      period = 'দুপুর';
    } else if (hour < 18) {
      period = 'বিকাল';
    } else if (hour < 20) {
      period = 'সন্ধ্যা';
    } else {
      period = 'রাত';
    }
    final h = (t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod)
        .toString()
        .padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$period ${_toBengaliDigits('$h:$m')}';
  }

  Future<void> _pickScheduleTimeRange({required bool isBengali}) async {
    final start = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
      helpText: 'Select Start Time',
    );
    if (start == null || !mounted) return;

    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (start.hour + 4) % 24, minute: start.minute),
      helpText: 'Select End Time',
    );
    if (end == null || !mounted) return;

    final formattedEn = '${_formatTimeEn(start)} - ${_formatTimeEn(end)}';
    final formattedBn = '${_formatTimeBn(start)} - ${_formatTimeBn(end)}';

    setState(() {
      if (isBengali) {
        _timeBn.text = formattedBn;
        if (_timeEn.text.trim().isEmpty) {
          _timeEn.text = formattedEn;
        }
      } else {
        _timeEn.text = formattedEn;
        if (_timeBn.text.trim().isEmpty) {
          _timeBn.text = formattedBn;
        }
      }
    });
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

  Widget _buildDepartmentSelector() {
    listenForAsyncError(
      context,
      ref,
      outdoorCategoryProvider(widget.scope),
    );
    final categoriesAsync = ref.watch(outdoorCategoryProvider(widget.scope));

    return categoriesAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Unable to load departments.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ),
            TextButton(
              onPressed: () =>
                  ref.read(outdoorCategoryProvider(widget.scope).notifier).refresh(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (categories) {
        if (categories.isEmpty) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.pricePink.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.pricePink.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No departments found. Please add a department first.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          await showDialog(
                            context: context,
                            builder: (_) =>
                                OutdoorCategoryFormDialog(scope: widget.scope),
                          );
                          await ref
                              .read(
                                outdoorCategoryProvider(widget.scope).notifier,
                              )
                              .refresh();
                        },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Department'),
                ),
              ],
            ),
          );
        }

        final validSelection = categories.any((c) => c.id == _selectedCategoryId)
            ? _selectedCategoryId
            : null;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DropdownButtonFormField<String?>(
            initialValue: validSelection,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Department',
              border: OutlineInputBorder(),
            ),
            hint: const Text('-- Select Department --'),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('None'),
              ),
              ...categories.map(
                (cat) => DropdownMenuItem<String?>(
                  value: cat.id,
                  child: Text(
                    cat.titleEn?.isNotEmpty == true
                        ? '${cat.titleEn} (${cat.title})'
                        : cat.title,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: _isSaving
                ? null
                : (val) => setState(() => _selectedCategoryId = val),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        _isEditing
            ? 'Edit ${widget.scope.screenTitle} Doctor'
            : 'Add ${widget.scope.screenTitle} Doctor',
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
                _sectionHeader('Department'),
                _buildDepartmentSelector(),

                _sectionHeader('1. Bengali (বাংলা) Details'),
                _field(
                  _nameBn,
                  'Name (Bengali)',
                  requiredField: true,
                  hint: 'e.g. ডাঃ অর্জুন সেন',
                  isBengali: true,
                ),
                _field(
                  _qualificationsBn,
                  'Qualifications (Bengali)',
                  hint: 'Comma separated, e.g. এমবিবিএস, এমডি',
                  isBengali: true,
                ),
                _field(
                  _expBadgeBn,
                  'Experience Badge (Bengali)',
                  hint: 'e.g. ১৫+ বছরের অভিজ্ঞতা',
                  isBengali: true,
                ),
                _field(
                  _dayBn,
                  'Schedule Day (Bengali)',
                  hint: 'e.g. সোম - শনি',
                  isBengali: true,
                ),
                _field(
                  _timeBn,
                  'Schedule Time (Bengali)',
                  hint: 'e.g. সকাল ১০:০০ - দুপুর ০২:০০',
                  isBengali: true,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.access_time),
                    tooltip: 'Pick Schedule Time',
                    onPressed: _isSaving
                        ? null
                        : () => _pickScheduleTimeRange(isBengali: true),
                  ),
                ),
                _field(
                  _addressBn,
                  'Address (Bengali)',
                  hint: 'e.g. রুম নং ২০২, দ্বিতীয় তলা',
                  maxLines: 2,
                  isBengali: true,
                ),

                _sectionHeader('2. English Details'),
                _field(
                  _nameEn,
                  'Name (English)',
                  requiredField: true,
                  hint: 'e.g. Dr. Arjun Sen',
                ),
                _field(
                  _qualificationsEn,
                  'Qualifications (English)',
                  hint: 'Comma separated, e.g. MBBS, MD',
                ),
                _field(
                  _expBadgeEn,
                  'Experience Badge (English)',
                  hint: 'e.g. 15+ Years Exp',
                ),
                _field(
                  _dayEn,
                  'Schedule Day (English)',
                  hint: 'e.g. Mon - Sat',
                ),
                _field(
                  _timeEn,
                  'Schedule Time (English)',
                  hint: 'e.g. 10:00 AM - 02:00 PM',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.access_time),
                    tooltip: 'Pick Schedule Time',
                    onPressed: _isSaving
                        ? null
                        : () => _pickScheduleTimeRange(isBengali: false),
                  ),
                ),
                _field(
                  _addressEn,
                  'Address (English)',
                  hint: 'e.g. Room 202, 2nd Floor',
                  maxLines: 2,
                ),

                _sectionHeader('3. Display Settings'),
                _field(
                  _sortOrderController,
                  'Sort Order',
                  hint: 'e.g. 0 (lower appears first)',
                  keyboardType: TextInputType.number,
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
              : Text(_isEditing ? 'Save Changes' : 'Create Doctor'),
        ),
      ],
    );
  }
}
