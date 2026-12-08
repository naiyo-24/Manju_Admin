import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'api_client.dart';

class UpdateInfo {
  final String version;
  final String packageUrl;
  final String? sha256;
  final String releaseNotes;
  final bool mandatory;

  const UpdateInfo({
    required this.version,
    required this.packageUrl,
    this.sha256,
    required this.releaseNotes,
    this.mandatory = false,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> json) {
    return UpdateInfo(
      version: (json['version'] as String? ?? '').trim(),
      packageUrl: (json['package_url'] as String? ?? '').trim(),
      sha256: json['sha256'] as String?,
      releaseNotes: (json['release_notes'] as String? ?? '').trim(),
      mandatory: json['mandatory'] as bool? ?? false,
    );
  }
}

class UpdateService {
  static String? get currentPlatform {
    if (kIsWeb) return null;
    if (Platform.isWindows) return 'windows-x64';
    if (Platform.isAndroid) return 'android';
    return null;
  }

  /// Returns [UpdateInfo] if a newer version is available, or `null` if up to date.
  static Future<UpdateInfo?> checkForUpdate() async {
    final platform = currentPlatform;
    if (platform == null) return null;

    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;

    final response = await ApiClient().dio.get(
      '/api/app/version',
      queryParameters: {'platform': platform},
    );

    final info = UpdateInfo.fromJson(response.data as Map<String, dynamic>);
    if (info.version.isEmpty || info.packageUrl.isEmpty) return null;

    if (_isNewerVersion(info.version, currentVersion)) {
      return info;
    }
    return null;
  }

  static bool _isNewerVersion(String latest, String current) {
    List<int> parse(String v) {
      final clean = v.split('+').first.split('-').first;
      return clean.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    }

    final l = parse(latest);
    final c = parse(current);
    final len = l.length > c.length ? l.length : c.length;
    for (int i = 0; i < len; i++) {
      final lv = i < l.length ? l[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (lv > cv) return true;
      if (lv < cv) return false;
    }
    return false;
  }

  static Future<void> downloadAndInstall(
    UpdateInfo info, {
    required void Function(double progress) onProgress,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final fileName = Platform.isWindows
        ? 'ManjuAdminSetup.exe'
        : 'manju_admin_update.apk';
    final filePath = '${tempDir.path}${Platform.pathSeparator}$fileName';

    final downloadDio = Dio();
    await downloadDio.download(
      info.packageUrl,
      filePath,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress(received / total);
        }
      },
    );

    // Verify SHA-256 if provided
    if (info.sha256 != null && info.sha256!.isNotEmpty) {
      final expected = info.sha256!.replaceFirst('sha256:', '').toLowerCase();
      final bytes = await File(filePath).readAsBytes();
      final actual = sha256.convert(bytes).toString().toLowerCase();
      if (actual != expected) {
        throw Exception('Update package checksum mismatch.');
      }
    }

    if (Platform.isWindows) {
      await Process.start(
        filePath,
        ['/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART'],
        mode: ProcessStartMode.detached,
      );
      exit(0);
    } else if (Platform.isAndroid) {
      final result = await OpenFilex.open(filePath);
      if (result.type != ResultType.done) {
        throw Exception('Could not open installer: ${result.message}');
      }
    }
  }
}
