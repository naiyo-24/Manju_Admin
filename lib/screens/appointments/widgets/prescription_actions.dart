import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

import '../../../models/appointment.dart';
import '../../../providers/appointment_provider.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';

/// Resolves a relative `/uploads/...` prescription path against [ApiClient.baseUrl].
String resolvePrescriptionUrl(String prescriptionUrl) {
  final trimmed = prescriptionUrl.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  return '${ApiClient.baseUrl}$normalized';
}

/// Returns `true` when [url] points to a PDF document.
bool isPrescriptionPdf(String url) {
  return url.toLowerCase().split('?').first.endsWith('.pdf');
}

/// Picks a `.pdf`, `.jpg`, `.jpeg`, `.png`, or `.webp` prescription file and
/// uploads it for [appointmentId]. Returns the updated [Appointment] on success,
/// or `null` if cancelled or failed.
Future<Appointment?> pickAndUploadPrescription({
  required BuildContext context,
  required WidgetRef ref,
  required String appointmentId,
}) async {
  final result = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
  );
  if (result == null) return null;

  final bytes = await result.readAsBytes();
  if (bytes.isEmpty) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selected file is empty.')),
      );
    }
    return null;
  }

  try {
    final updated = await ref
        .read(appointmentProvider.notifier)
        .uploadPrescription(appointmentId, bytes, result.name);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prescription uploaded. Appointment marked COMPLETED.'),
        ),
      );
    }
    return updated;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
    return null;
  }
}

/// Downloads the prescription file via the authenticated endpoint
/// `GET /api/appointments/{id}/download-prescription`, keeping its original
/// file extension, and saves/opens it.
Future<void> downloadAppointmentPrescriptionPdf({
  required BuildContext context,
  required WidgetRef ref,
  required String appointmentId,
  String? fallbackUrl,
}) async {
  try {
    final result = await ref
        .read(appointmentProvider.notifier)
        .downloadPrescriptionPdf(appointmentId, fallbackUrl: fallbackUrl);

    final ext = result.fileName.contains('.')
        ? result.fileName.split('.').last.toLowerCase()
        : 'pdf';

    final savedUri = await FilePicker.saveFile(
      fileName: result.fileName,
      bytes: result.bytes,
      type: FileType.custom,
      allowedExtensions: [ext],
    );

    if (!kIsWeb && savedUri != null) {
      final path =
          savedUri.scheme == 'file' ? savedUri.toFilePath() : savedUri.toString();
      if (path.isNotEmpty) {
        await OpenFilex.open(path);
      }
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${result.fileName} downloaded.')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

/// Opens a preview dialog for an uploaded image prescription, or downloads/opens
/// the actual uploaded PDF file from `prescriptionUrl`.
Future<void> viewUploadedPrescription({
  required BuildContext context,
  required WidgetRef ref,
  required Appointment appointment,
}) async {
  final rawUrl = appointment.prescriptionUrl;
  if (rawUrl == null || rawUrl.trim().isEmpty) return;

  final fullUrl = resolvePrescriptionUrl(rawUrl);

  if (isPrescriptionPdf(rawUrl)) {
    try {
      final bytes = await ref
          .read(appointmentProvider.notifier)
          .downloadUploadedPrescription(fullUrl);
      final uri = Uri.tryParse(fullUrl);
      final fileName =
          (uri?.pathSegments.isNotEmpty == true &&
                  uri!.pathSegments.last.contains('.'))
              ? uri.pathSegments.last
              : 'uploaded_prescription.pdf';

      final savedUri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (!kIsWeb && savedUri != null) {
        final path = savedUri.scheme == 'file'
            ? savedUri.toFilePath()
            : savedUri.toString();
        if (path.isNotEmpty) {
          await OpenFilex.open(path);
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
    return;
  }
  if (!context.mounted) return;

  await showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Uploaded Prescription',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: InteractiveViewer(
                    child: Image.network(
                      fullUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Unable to load prescription image.',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await downloadAppointmentPrescriptionPdf(
                      context: context,
                      ref: ref,
                      appointmentId: appointment.id,
                      fallbackUrl: rawUrl,
                    );
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Download'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
