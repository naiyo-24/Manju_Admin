import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../models/medicine_order.dart';
import '../../../providers/medicine_order_provider.dart';
import '../../../themes/app_theme.dart';

bool _isImageFileName(String name) {
  final lower = name.toLowerCase();
  return lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.webp') ||
      lower.endsWith('.gif');
}

/// Fetches the prescription via authenticated `GET /api/medicine-orders/{id}/prescription`.
/// Previews images in a dialog (with Download button) or saves/opens other file formats directly.
Future<void> viewOrDownloadMedicinePrescription({
  required BuildContext context,
  required WidgetRef ref,
  required MedicineOrder order,
}) async {
  if (!order.hasPrescription) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No prescription uploaded')),
      );
    }
    return;
  }
  try {
    final result = await ref
        .read(medicineOrderProvider.notifier)
        .downloadPrescription(order.id, fallbackUrl: order.prescriptionUrl);

    if (!context.mounted) return;

    if (_isImageFileName(result.fileName)) {
      await showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: AppTheme.backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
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
                          'Order Prescription',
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
                        child: Image.memory(
                          result.bytes,
                          fit: BoxFit.contain,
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
                        await _saveFileBytes(
                          context: context,
                          bytes: result.bytes,
                          fileName: result.fileName,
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
      return;
    }

    await _saveFileBytes(
      context: context,
      bytes: result.bytes,
      fileName: result.fileName,
    );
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

Future<void> _saveFileBytes({
  required BuildContext context,
  required Uint8List bytes,
  required String fileName,
}) async {
  final ext = fileName.contains('.')
      ? fileName.split('.').last.toLowerCase()
      : null;

  if (!kIsWeb && Platform.isWindows) {
    final tempDir = await getTemporaryDirectory();
    final filePath = '${tempDir.path}${Platform.pathSeparator}$fileName';
    await File(filePath).writeAsBytes(bytes, flush: true);
    await Process.run('cmd', ['/c', 'start', '', filePath]);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$fileName opened.')),
      );
    }
    return;
  }

  final savedUri = await FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    type: ext != null ? FileType.custom : FileType.any,
    allowedExtensions: ext != null ? [ext] : null,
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
      SnackBar(content: Text('$fileName downloaded.')),
    );
  }
}
