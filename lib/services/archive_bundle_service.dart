import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'call_log_archive_service.dart';
import 'sms_archive_service.dart';

/// Creates a single export folder that contains call + SMS archive outputs,
/// then optionally zips it for easy sharing.
///
/// This is intentionally **user-initiated** and does not send anything itself.
class ArchiveBundleService {
  static Future<Map<String, dynamic>> createAndZip({
    bool includeCalls = true,
    bool includeSms = true,
    bool refreshFromSystem = true,
  }) async {
    if (kIsWeb) return {'error': 'web_not_supported'};

    final DateTime now = DateTime.now();
    final id = _timestampId(now);

    final baseDir = await _baseExportDir();
    final exportRoot = Directory('${baseDir.path}/birthday_reminder_exports');
    if (!await exportRoot.exists()) {
      await exportRoot.create(recursive: true);
    }

    final bundleDir = Directory('${exportRoot.path}/bundle_$id');
    await bundleDir.create(recursive: true);

    Map<String, dynamic>? callSync;
    Map<String, dynamic>? smsSync;
    int copiedCallFiles = 0;
    int copiedSmsEntries = 0;

    if (Platform.isAndroid) {
      if (includeCalls) {
        if (refreshFromSystem) {
          callSync = await CallLogArchiveService.syncWithSystemLog();
        }
        final callsDir = Directory('${bundleDir.path}/calls');
        copiedCallFiles = await CallLogArchiveService.copyExportsTo(callsDir);
      }

      if (includeSms) {
        if (refreshFromSystem) {
          smsSync = await SmsArchiveService.syncWithSystemSms();
        }
        final smsDir = Directory('${bundleDir.path}/sms');
        copiedSmsEntries = await SmsArchiveService.copyExportsTo(smsDir);
      }
    }

    final meta = <String, dynamic>{
      'createdAt': now.toIso8601String(),
      'platform': Platform.operatingSystem,
      'includeCalls': includeCalls,
      'includeSms': includeSms,
      'refreshFromSystem': refreshFromSystem,
      'callSync': callSync,
      'smsSync': smsSync,
      'copiedCallFiles': copiedCallFiles,
      'copiedSmsEntries': copiedSmsEntries,
    };
    await File('${bundleDir.path}/meta.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert(meta),
    );

    final zipPath = '${exportRoot.path}/bundle_$id.zip';
    try {
      final encoder = ZipFileEncoder();
      encoder.create(zipPath);
      encoder.addDirectory(bundleDir, includeDirName: true);
      encoder.close();
    } catch (e) {
      debugPrint('Zip failed: $e');
      return {
        'error': 'zip_failed',
        'dir': bundleDir.path,
        'zip': null,
        'meta': meta,
      };
    }

    return {
      'dir': bundleDir.path,
      'zip': zipPath,
      'meta': meta,
    };
  }

  static Future<Directory> _baseExportDir() async {
    if (Platform.isAndroid) {
      final dir = await getExternalStorageDirectory();
      if (dir != null) return dir;
    }
    return getApplicationDocumentsDirectory();
  }

  static String _timestampId(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}${two(dt.month)}${two(dt.day)}_${two(dt.hour)}${two(dt.minute)}${two(dt.second)}';
  }
}

