import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/registered_user.dart';
import 'settings_service.dart';
import 'user_registry_service.dart';

/// Sends registered users to an admin endpoint when connectivity is available.
///
/// The endpoint URL is configured via `SettingsService.adminSyncUrlNotifier`.
class UserSyncService {
  static StreamSubscription<List<ConnectivityResult>>? _sub;
  static bool _syncing = false;

  static Future<void> init() async {
    if (kIsWeb) return;
    _sub ??= Connectivity().onConnectivityChanged.listen((results) {
      if (!_isOnline(results)) return;
      unawaited(syncAll());
    });

    final current = await Connectivity().checkConnectivity();
    if (_isOnline(current)) {
      unawaited(syncAll());
    }
  }

  static Future<Map<String, dynamic>> syncAll() async {
    if (_syncing) return {'skipped': 'already_syncing'};
    if (!SettingsService.adminSyncEnabledNotifier.value) {
      return {'skipped': 'disabled'};
    }

    final url = SettingsService.adminSyncUrlNotifier.value.trim();
    if (url.isEmpty) return {'skipped': 'no_url'};

    _syncing = true;
    try {
      final users = await UserRegistryService.readAll();
      final pending = users.where((u) => u.syncedAtMs == null).toList();
      if (pending.isEmpty) return {'ok': true, 'sent': 0};

      final payload = {
        'sentAt': DateTime.now().toIso8601String(),
        'users': pending
            .map(
              (u) => {
                'id': u.id,
                'username': u.username,
                'email': u.email,
                'createdAtMs': u.createdAtMs,
              },
            )
            .toList(),
      };

      final res = await http.post(
        Uri.parse(url),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (res.statusCode < 200 || res.statusCode >= 300) {
        return {
          'error': 'http_${res.statusCode}',
          'body': res.body,
        };
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final updated = users
          .map(
            (u) => u.syncedAtMs == null ? u.copyWith(syncedAtMs: now) : u,
          )
          .toList();
      await UserRegistryService.writeAll(updated);

      return {'ok': true, 'sent': pending.length};
    } catch (e) {
      return {'error': e.toString()};
    } finally {
      _syncing = false;
    }
  }

  static bool isSynced(RegisteredUser user) => user.syncedAtMs != null;

  static Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
  }

  static bool _isOnline(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    if (results.contains(ConnectivityResult.none)) return false;
    return true;
  }
}
