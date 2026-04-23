import 'dart:convert';
import 'dart:io';

import 'package:call_log/call_log.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Archives new call log entries into a local file and supports TXT export.
///
/// - Works only on Android (uses call_log).
/// - Requests `Permission.phone` when needed.
/// - Stores data in app-specific storage, so no extra storage permission required.
class CallLogArchiveService {
  static const _archiveFileName = 'call_log_archive.json';
  static const _incomingFileName = 'Gelen jan.txt';
  static const _outgoingFileName = 'Giden jan.txt';
  static const _missedFileName = 'Alynmadyk jan.txt';

  /// Run without awaiting to keep UI fast; logs errors only.
  static Future<void> syncInBackground() async {
    final result = await syncWithSystemLog();
    debugPrint('CallLog archive sync: $result');
  }

  /// Reads device call log, appends unseen entries to archive, and returns stats.
  ///
  /// Returns a map with keys:
  /// - error: string if failed or unsupported
  /// - added: number of new rows appended
  /// - total: total rows stored after sync
  /// - path: archive file path
  static Future<Map<String, dynamic>> syncWithSystemLog() async {
    if (kIsWeb) return {'error': 'web_not_supported'};
    if (!Platform.isAndroid) return {'error': 'android_only'};

    final permission = await Permission.phone.request();
    if (!permission.isGranted) return {'error': 'permission_denied'};

    Iterable<CallLogEntry> entries;
    try {
      entries = await CallLog.get();
    } catch (e) {
      return {'error': e.toString()};
    }

    final archiveFile = await _archiveFile();
    final List<Map<String, dynamic>> stored = await _readArchive(archiveFile);
    final existingKeys = stored.map(_entryKey).toSet();

    int added = 0;
    for (final entry in entries) {
      final mapped = _mapFromEntry(entry);
      final key = _entryKey(mapped);
      if (existingKeys.add(key)) {
        stored.add(mapped);
        added++;
      }
    }

    await archiveFile.writeAsString(jsonEncode(stored));
    await _writeTxtExports(stored);
    return {
      'added': added,
      'total': stored.length,
      'path': archiveFile.path,
    };
  }

  /// Generates/refreshes three TXT files (incoming, outgoing, missed).
  /// Returns directory path that contains the files.
  static Future<String?> exportTxtFiles() async {
    if (kIsWeb) return null;
    final archiveFile = await _archiveFile();
    if (!await archiveFile.exists()) return null;

    final List<Map<String, dynamic>> stored = await _readArchive(archiveFile);
    if (stored.isEmpty) return null;

    await _writeTxtExports(stored);
    final dir = await _storageDir();
    return dir.path;
  }

  // Helpers
  static Future<Directory> _storageDir() async {
    if (Platform.isAndroid) {
      // App-specific external dir is user-visible in some file managers.
      final dir = await getExternalStorageDirectory();
      if (dir != null) return dir;
    }
    return await getApplicationDocumentsDirectory();
  }

  static Future<File> _archiveFile() async {
    final dir = await _storageDir();
    return File('${dir.path}/$_archiveFileName');
  }

  static Future<List<Map<String, dynamic>>> _readArchive(File file) async {
    if (!await file.exists()) return [];
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {
      // ignore malformed file; recreate
    }
    return [];
  }

  static Map<String, dynamic> _mapFromEntry(CallLogEntry entry) {
    return {
      'name': entry.name ?? '',
      'number': entry.number ?? '',
      'timestamp': entry.timestamp ?? 0,
      'durationSeconds': entry.duration ?? 0,
      'callType': entry.callType?.name ?? entry.callType.toString(),
    };
  }

  static String _entryKey(Map<String, dynamic> row) {
    final ts = row['timestamp'] ?? 0;
    final num = row['number'] ?? '';
    final type = row['callType'] ?? '';
    final dur = row['durationSeconds'] ?? 0;
    return '$ts|$num|$type|$dur';
  }

  static String _formatDate(int ts) {
    DateTime d;
    if (ts > 9999999999999) {
      d = DateTime.fromMicrosecondsSinceEpoch(ts);
    } else {
      d = DateTime.fromMillisecondsSinceEpoch(ts);
    }
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  static String _formatDurationHms(int seconds) {
    final s = seconds.clamp(0, 24 * 3600 * 10); // clamp to reasonable range
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(h)}:${two(m)}:${two(sec)}';
  }

  static Future<void> _writeTxtExports(
    List<Map<String, dynamic>> stored,
  ) async {
    stored.sort((a, b) =>
        ((b['timestamp'] ?? 0) as int).compareTo((a['timestamp'] ?? 0) as int));

    List<Map<String, dynamic>> incoming = [];
    List<Map<String, dynamic>> outgoing = [];
    List<Map<String, dynamic>> missed = [];

    for (final row in stored) {
      final type = (row['callType'] as String? ?? '').toLowerCase();
      switch (type) {
        case 'incoming':
          incoming.add(row);
          break;
        case 'outgoing':
          outgoing.add(row);
          break;
        case 'missed':
          missed.add(row);
          break;
        default:
          break;
      }
    }

    final dir = await _storageDir();
    await _writeCategoryTxt(
      file: File('${dir.path}/$_incomingFileName'),
      header: 'Ad/No\tWagt (hh:mm:ss)\tSene',
      rows: incoming,
    );
    await _writeCategoryTxt(
      file: File('${dir.path}/$_outgoingFileName'),
      header: 'Ad/No\tWagt (hh:mm:ss)\tSene',
      rows: outgoing,
    );
    await _writeCategoryTxt(
      file: File('${dir.path}/$_missedFileName'),
      header: 'Ad/No\tStatus\tSene',
      rows: missed,
      missed: true,
    );
  }

  static Future<void> _writeCategoryTxt({
    required File file,
    required String header,
    required List<Map<String, dynamic>> rows,
    bool missed = false,
  }) async {
    final buf = StringBuffer()..writeln(header);
    for (final row in rows) {
      final name = (row['name'] as String? ?? '').trim();
      final number = (row['number'] as String? ?? '').trim();
      final who = name.isNotEmpty ? name : (number.isNotEmpty ? number : '—');
      final ts = row['timestamp'] as int? ?? 0;
      final date = _formatDate(ts);
      if (missed) {
        buf.writeln('$who\tAlynmadyk\t$date');
      } else {
        final dur = _formatDurationHms(row['durationSeconds'] as int? ?? 0);
        buf.writeln('$who\t$dur\t$date');
      }
    }
    await file.writeAsString(buf.toString());
  }

  /// Copies archived JSON + TXT exports into [destDir].
  ///
  /// Returns how many files were copied.
  static Future<int> copyExportsTo(Directory destDir) async {
    if (kIsWeb) return 0;

    if (!await destDir.exists()) {
      await destDir.create(recursive: true);
    }

    final srcDir = await _storageDir();
    int copied = 0;

    Future<void> copyIfExists(String fileName) async {
      final src = File('${srcDir.path}/$fileName');
      if (!await src.exists()) return;
      final dst = File('${destDir.path}/$fileName');
      await src.copy(dst.path);
      copied++;
    }

    await copyIfExists(_archiveFileName);
    await copyIfExists(_incomingFileName);
    await copyIfExists(_outgoingFileName);
    await copyIfExists(_missedFileName);

    return copied;
  }
}
