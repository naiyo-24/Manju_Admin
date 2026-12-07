import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/outdoor_models.dart';
import '../../../providers/outdoor_providers.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';
import 'outdoor_doctor_form_dialog.dart';

class OutdoorDoctorDetailsDialog extends ConsumerStatefulWidget {
  final OutdoorDoctor doctor;
  final DisplayScope scope;

  const OutdoorDoctorDetailsDialog({
    super.key,
    required this.doctor,
    this.scope = DisplayScope.outdoor,
  });

  @override
  ConsumerState<OutdoorDoctorDetailsDialog> createState() =>
      _OutdoorDoctorDetailsDialogState();
}

class _OutdoorDoctorDetailsDialogState
    extends ConsumerState<OutdoorDoctorDetailsDialog> {
  bool _isDeleting = false;

  String? _resolveUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
  }

  Widget _row(String label, String? value) {
    if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: const Text('Delete Doctor?'),
        content: Text('Delete "${widget.doctor.nameEn}"?'),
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
    if (confirmed != true) return;

    setState(() => _isDeleting = true);
    try {
      await ref
          .read(outdoorDoctorProvider(widget.scope).notifier)
          .deleteDoctor(widget.doctor.id);
      if (mounted) Navigator.pop(context);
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
  Widget build(BuildContext context) {
    final d = widget.doctor;
    final photoUrl = _resolveUrl(d.imageUrl);
    final diseaseUrl = _resolveUrl(d.diseaseImageUrl);

    return AlertDialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        d.nameEn.isNotEmpty ? d.nameEn : d.name,
        style: const TextStyle(
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor:
                        AppTheme.primaryGreen.withValues(alpha: 0.1),
                    backgroundImage:
                        photoUrl != null ? NetworkImage(photoUrl) : null,
                    child: photoUrl == null
                        ? const Icon(
                            Icons.person,
                            color: AppTheme.primaryGreen,
                            size: 30,
                          )
                        : null,
                  ),
                  const SizedBox(width: 16),
                  if (diseaseUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        diseaseUrl,
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Bengali Details',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
              _row('Name', d.name),
              _row('Department', d.category?.title ?? d.specialty),
              _row('Qualifications', d.qualifications.join(', ')),
              _row('Experience', d.experienceBadge),
              _row('Day', d.scheduleDay),
              _row('Time', d.scheduleTime),
              _row('Address', d.address),
              const Divider(height: 24),
              const Text(
                'English Details',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryGreen,
                ),
              ),
              const SizedBox(height: 8),
              _row('Name', d.nameEn),
              _row('Department', d.category?.titleEn ?? d.specialtyEn),
              _row('Qualifications', d.qualificationsEn.join(', ')),
              _row('Experience', d.experienceBadgeEn),
              _row('Day', d.scheduleDayEn),
              _row('Time', d.scheduleTimeEn),
              _row('Address', d.addressEn),
              const Divider(height: 24),
              _row('Screen', widget.scope.screenTitle),
              _row('Active', d.isActive ? 'Yes' : 'No'),
              _row('Sort Order', d.sortOrder.toString()),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isDeleting ? null : _confirmDelete,
          child: const Text(
            'Delete',
            style: TextStyle(color: AppTheme.pricePink),
          ),
        ),
        TextButton(
          onPressed: _isDeleting
              ? null
              : () {
                  Navigator.pop(context);
                  showDialog(
                    context: context,
                    builder: (_) => OutdoorDoctorFormDialog(
                      existing: d,
                      scope: widget.scope,
                    ),
                  );
                },
          child: const Text('Edit'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
