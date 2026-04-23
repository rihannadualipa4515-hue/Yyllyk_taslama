import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/registered_user.dart';

/// Persists registered users in a JSON file on-device.
///
/// This is local storage. Online syncing (if any) is handled elsewhere.
class UserRegistryService {
  static const _fileName = 'registered_users.json';

  static Future<File?> _file() async {
    if (kIsWeb) return null;
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  static Future<List<RegisteredUser>> readAll() async {
    final file = await _file();
    if (file == null) return [];
    if (!await file.exists()) return [];
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => RegisteredUser.fromJson(Map<String, dynamic>.from(e)))
            .where((u) => u.id.isNotEmpty && u.email.isNotEmpty)
            .toList();
      }
    } catch (_) {
      // ignore malformed file
    }
    return [];
  }

  static Future<void> writeAll(List<RegisteredUser> users) async {
    final file = await _file();
    if (file == null) return;
    final dir = file.parent;
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      const JsonEncoder.withIndent('  ')
          .convert(users.map((u) => u.toJson()).toList()),
    );
    await tmp.rename(file.path);
  }

  static Future<void> upsert(RegisteredUser user) async {
    final users = await readAll();
    final idx = users.indexWhere((u) => u.id == user.id);
    if (idx >= 0) {
      users[idx] = user;
    } else {
      users.add(user);
    }
    await writeAll(users);
  }

  static Future<RegisteredUser?> findByEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    final users = await readAll();
    for (final u in users) {
      if (u.email.trim().toLowerCase() == normalized) return u;
    }
    return null;
  }

  static Future<RegisteredUser?> findByUsername(String username) async {
    final normalized = username.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final users = await readAll();
    for (final u in users) {
      if (u.username.trim().toLowerCase() == normalized) return u;
    }
    return null;
  }
}
