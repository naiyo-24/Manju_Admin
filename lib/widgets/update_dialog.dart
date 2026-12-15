import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/update_service.dart';
import '../themes/app_theme.dart';

Future<void> checkAndPromptUpdate(BuildContext context) async {
  if (kIsWeb) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Web App Updates Automatically on Page Refresh.'),
      ),
    );
    return;
  }

  try {
    final info = await UpdateService.checkForUpdate();
    if (!context.mounted) return;

    if (info == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You Are On The Latest Version!')),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: !info.mandatory,
      builder: (ctx) => _UpdateDialog(info: info),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed To Check for Updates: $e')),
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  final UpdateInfo info;
  const _UpdateDialog({required this.info});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0;
  String? _error;

  Future<void> _startUpdate() async {
    setState(() {
      _isDownloading = true;
      _progress = 0;
      _error = null;
    });

    try {
      await UpdateService.downloadAndInstall(
        widget.info,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _error = 'Update failed. Please Check Your Connection And Try Again.';
        });
      }
    }
  }

  String _cleanReleaseNotes(String raw) {
    return raw
        .split('\n')
        .where(
          (line) => !RegExp(
            r'full\s+changelog|https?://github\.com',
            caseSensitive: false,
          ).hasMatch(line),
        )
        .join('\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final notes = _cleanReleaseNotes(widget.info.releaseNotes);
    return AlertDialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Update Available (v${widget.info.version})',
        style: const TextStyle(
          color: AppTheme.primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (notes.isNotEmpty) ...[
              Text(
                notes,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
            ],
            if (_isDownloading) ...[
              LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                color: AppTheme.primaryGreen,
                backgroundColor: AppTheme.accentGreen.withValues(alpha: 0.2),
              ),
              const SizedBox(height: 8),
              Text(
                'Downloading... ${(_progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!widget.info.mandatory && !_isDownloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: _isDownloading ? null : _startUpdate,
          child: Text(_isDownloading ? 'Updating...' : 'Update Now'),
        ),
      ],
    );
  }
}
