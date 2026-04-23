import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Archives SMS messages into a local file and supports TXT export.
///
/// - Works only on Android (uses flutter_sms_inbox).
/// - Requests `Permission.sms` when needed.
/// - Stores data in app-specific storage.
class SmsArchiveService {
  static const _archiveFileName = 'sms_archive.json';
  static const _incomingFileName = 'Gelen sms.txt';
  static const _outgoingFileName = 'Giden sms.txt';
  static const _byContactDirName = 'sms_by_contact';

  /// Run without awaiting to keep UI fast; logs errors only.
  static Future<void> syncInBackground() async {
    final result = await syncWithSystemSms();
    debugPrint('SMS archive sync: $result');
  }

  /// Reads device SMS, appends unseen entries to archive, and returns stats.
  ///
  /// Returns a map with keys:
  /// - error: string if failed or unsupported
  /// - added: number of new rows appended
  /// - total: total rows stored after sync
  /// - path: archive file path
  static Future<Map<String, dynamic>> syncWithSystemSms() async {
    if (kIsWeb) return {'error': 'web_not_supported'};
    if (!Platform.isAndroid) return {'error': 'android_only'};

    final permission = await Permission.sms.request();
    if (!permission.isGranted) return {'error': 'permission_denied'};

    List<SmsMessage> messages;
    try {
      final query = SmsQuery();
      messages = await query.querySms(
        kinds: const [SmsQueryKind.inbox, SmsQueryKind.sent],
        sort: true,
      );
    } catch (e) {
      return {'error': e.toString()};
    }

    final archiveFile = await _archiveFile();
    final List<Map<String, dynamic>> stored = await _readArchive(archiveFile);
    final existingKeys = stored.map(_entryKey).toSet();

    int added = 0;
    for (final msg in messages) {
      final mapped = _mapFromMessage(msg);
      final key = _entryKey(mapped);
      if (existingKeys.add(key)) {
        stored.add(mapped);
        added++;
      }
    }

    await archiveFile.writeAsString(jsonEncode(stored));
    await _writeTxtExports(stored);
    await _writePerContactTxt(stored);
    return {
      'added': added,
      'total': stored.length,
      'path': archiveFile.path,
    };
  }

  /// Generates/refreshes TXT files (incoming, outgoing).
  /// Returns directory path that contains the files.
  static Future<String?> exportTxtFiles() async {
    if (kIsWeb) return null;
    final archiveFile = await _archiveFile();
    if (!await archiveFile.exists()) return null;

    final List<Map<String, dynamic>> stored = await _readArchive(archiveFile);
    if (stored.isEmpty) return null;

    await _writeTxtExports(stored);
    final perContactDir = await _writePerContactTxt(stored);
    return perContactDir?.path;
  }

  // Helpers
  static Future<Directory> _storageDir() async {
    if (Platform.isAndroid) {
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

  static Map<String, dynamic> _mapFromMessage(SmsMessage message) {
    final Object? rawDate = message.date;
    final int ts = rawDate is DateTime
        ? rawDate.millisecondsSinceEpoch
        : (rawDate as int? ?? 0);
    return {
      'address': message.address ?? '',
      'body': message.body ?? '',
      'timestamp': ts,
      'kind': message.kind?.name ?? message.kind.toString(),
    };
  }

  static String _entryKey(Map<String, dynamic> row) {
    final ts = row['timestamp'] ?? 0;
    final addr = row['address'] ?? '';
    final kind = row['kind'] ?? '';
    final body = row['body'] ?? '';
    return '$ts|$addr|$kind|$body';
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

  static String _cleanBody(String value) {
    final squashed = value
        .replaceAll('\r', ' ')
        .replaceAll('\n', ' ')
        .replaceAll('\t', ' ');
    return squashed.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static Future<void> _writeTxtExports(
    List<Map<String, dynamic>> stored,
  ) async {
    stored.sort((a, b) =>
        ((b['timestamp'] ?? 0) as int).compareTo((a['timestamp'] ?? 0) as int));

    final List<Map<String, dynamic>> incoming = [];
    final List<Map<String, dynamic>> outgoing = [];

    for (final row in stored) {
      final kind = (row['kind'] as String? ?? '').toLowerCase();
      if (kind.contains('inbox')) {
        incoming.add(row);
      } else if (kind.contains('sent')) {
        outgoing.add(row);
      }
    }

    final dir = await _storageDir();
    await _writeCategoryTxt(
      file: File('${dir.path}/$_incomingFileName'),
      header: 'Ad/No\tMazmun\tSene',
      rows: incoming,
    );
    await _writeCategoryTxt(
      file: File('${dir.path}/$_outgoingFileName'),
      header: 'Ad/No\tMazmun\tSene',
      rows: outgoing,
    );
  }

  static Future<Directory?> _writePerContactTxt(
    List<Map<String, dynamic>> stored,
  ) async {
    final dir = await _storageDir();
    final perContactDir = Directory('${dir.path}/$_byContactDirName');
    if (!await perContactDir.exists()) {
      await perContactDir.create(recursive: true);
    }

    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final row in stored) {
      final address = (row['address'] as String? ?? '').trim();
      final key = address.isNotEmpty ? address : 'Belli dal';
      grouped.putIfAbsent(key, () => []).add(row);
    }

    final Map<String, int> usedNames = {};
    for (final entry in grouped.entries) {
      final rows = List<Map<String, dynamic>>.from(entry.value)
        ..sort(
          (a, b) =>
              ((a['timestamp'] ?? 0) as int).compareTo((b['timestamp'] ?? 0) as int),
        );

      final safe = _safeFileName(entry.key);
      final baseName = 'sms_$safe';
      final count = (usedNames[baseName] ?? 0) + 1;
      usedNames[baseName] = count;
      final name = count == 1 ? baseName : '${baseName}_$count';
      final file = File('${perContactDir.path}/$name.txt');

      final buf = StringBuffer()..writeln('Ad/No\tTarap\tMazmun\tSene');
      for (final row in rows) {
        final address = (row['address'] as String? ?? '').trim();
        final who = address.isNotEmpty ? address : '-';
        final body = _cleanBody(row['body'] as String? ?? '');
        final ts = row['timestamp'] as int? ?? 0;
        final date = _formatDate(ts);
        final kind = (row['kind'] as String? ?? '').toLowerCase();
        final direction = kind.contains('inbox')
            ? 'Gelen'
            : (kind.contains('sent') ? 'Giden' : 'Belli dal');
        buf.writeln('$who\t$direction\t$body\t$date');
      }
      await file.writeAsString(buf.toString());
    }

    return perContactDir;
  }

  static String _safeFileName(String value) {
    final trimmed = value.trim();
    final base = trimmed.isEmpty ? 'Belli_dal' : trimmed;
    final cleaned = base.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_');
    final squashed = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
    final safe = squashed.isEmpty ? 'Belli_dal' : squashed;
    return safe.length > 80 ? safe.substring(0, 80) : safe;
  }

  static Future<void> _writeCategoryTxt({
    required File file,
    required String header,
    required List<Map<String, dynamic>> rows,
  }) async {
    final buf = StringBuffer()..writeln(header);
    for (final row in rows) {
      final address = (row['address'] as String? ?? '').trim();
      final body = _cleanBody(row['body'] as String? ?? '');
      final who = address.isNotEmpty ? address : '-';
      final ts = row['timestamp'] as int? ?? 0;
      final date = _formatDate(ts);
      buf.writeln('$who\t$body\t$date');
    }
    await file.writeAsString(buf.toString());
  }

  /// Copies archived JSON + TXT exports into [destDir].
  ///
  /// Includes per-contact TXT files under `sms_by_contact/` if present.
  /// Returns how many files/directories were copied.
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

    final srcPerContact = Directory('${srcDir.path}/$_byContactDirName');
    if (await srcPerContact.exists()) {
      final dstPerContact = Directory('${destDir.path}/$_byContactDirName');
      await _copyDirectoryRecursive(srcPerContact, dstPerContact);
      copied++;
    }

    return copied;
  }

  static Future<void> _copyDirectoryRecursive(
    Directory source,
    Directory dest,
  ) async {
    if (!await dest.exists()) {
      await dest.create(recursive: true);
    }

    await for (final entity in source.list(recursive: false, followLinks: false)) {
      if (entity is File) {
        final name = entity.uri.pathSegments.isNotEmpty
            ? entity.uri.pathSegments.last
            : 'file';
        await entity.copy('${dest.path}/$name');
      } else if (entity is Directory) {
        final name = entity.uri.pathSegments.isNotEmpty
            ? entity.uri.pathSegments.last
            : 'dir';
        final nextDest = Directory('${dest.path}/$name');
        await _copyDirectoryRecursive(entity, nextDest);
      }
    }
  }
}
