import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';

const List<String> kOutdoorMediaExtensions = [
  'png',
  'jpg',
  'jpeg',
  'webp',
  'mp4',
  'mov',
  'webm',
  'mkv',
  'avi',
];

bool isVideoFileName(String? name) {
  if (name == null || name.isEmpty) return false;
  final lower = name.toLowerCase().split('?').first;
  return lower.endsWith('.mp4') ||
      lower.endsWith('.mov') ||
      lower.endsWith('.webm') ||
      lower.endsWith('.mkv') ||
      lower.endsWith('.avi');
}

String? resolveMediaUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  return url.startsWith('/') ? '${ApiClient.baseUrl}$url' : url;
}

/// Renders a compact media preview (video badge, network image, or fallback icon).
class OutdoorMediaPreview extends StatelessWidget {
  final String? imageUrl;
  final String? videoUrl;
  final IconData fallbackIcon;
  final double size;

  const OutdoorMediaPreview({
    super.key,
    this.imageUrl,
    this.videoUrl,
    required this.fallbackIcon,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedVideo = resolveMediaUrl(videoUrl);
    if (resolvedVideo != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.indigo.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.play_circle_fill, color: Colors.indigo, size: 22),
            Text(
              'Video',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.indigo,
              ),
            ),
          ],
        ),
      );
    }

    final resolvedImage = resolveMediaUrl(imageUrl);
    if (resolvedImage != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          resolvedImage,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(),
        ),
      );
    }

    return _fallback();
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(fallbackIcon, color: AppTheme.primaryGreen),
    );
  }
}

/// Form field for picking an image or video file and previewing current media.
class OutdoorMediaPickerField extends StatelessWidget {
  final Uint8List? localBytes;
  final String? localFileName;
  final String? existingImageUrl;
  final String? existingVideoUrl;
  final bool disabled;
  final void Function(Uint8List bytes, String fileName) onPicked;

  const OutdoorMediaPickerField({
    super.key,
    this.localBytes,
    this.localFileName,
    this.existingImageUrl,
    this.existingVideoUrl,
    this.disabled = false,
    required this.onPicked,
  });

  Future<void> _pick() async {
    final PlatformFile? result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: kOutdoorMediaExtensions,
    );
    if (result == null) return;
    final bytes = await result.readAsBytes();
    onPicked(bytes, result.name);
  }

  @override
  Widget build(BuildContext context) {
    final hasLocalVideo = localBytes != null && isVideoFileName(localFileName);
    final hasLocalImage = localBytes != null && !hasLocalVideo;
    final resolvedVideo = resolveMediaUrl(existingVideoUrl);
    final resolvedImage = resolveMediaUrl(existingImageUrl);

    Widget preview;
    String statusText;

    if (hasLocalVideo) {
      preview = const Icon(
        Icons.play_circle_fill,
        color: Colors.indigo,
        size: 36,
      );
      statusText = 'Selected video: $localFileName';
    } else if (hasLocalImage) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          localBytes!,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
        ),
      );
      statusText = 'Selected image: $localFileName';
    } else if (resolvedVideo != null) {
      preview = const Icon(
        Icons.play_circle_fill,
        color: Colors.indigo,
        size: 36,
      );
      statusText = 'Current video: ${existingVideoUrl!.split('/').last}';
    } else if (resolvedImage != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          resolvedImage,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(
            Icons.perm_media,
            color: AppTheme.primaryGreen,
            size: 32,
          ),
        ),
      );
      statusText = 'Current image uploaded';
    } else {
      preview = const Icon(
        Icons.perm_media,
        color: AppTheme.primaryGreen,
        size: 32,
      );
      statusText = 'Upload Image or Video (PNG, JPG, MP4, MOV...)';
    }

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: disabled ? null : _pick,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppTheme.primaryGreen.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            preview,
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                statusText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.upload_file, color: AppTheme.primaryGreen),
          ],
        ),
      ),
    );
  }
}
