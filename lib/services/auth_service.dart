import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../models/registered_user.dart';
import 'user_registry_service.dart';

class AuthService {
  AuthService._();

  static const _boxName = 'auth';
  static const _currentUserIdKey = 'currentUserId';
  static const _credBoxName = 'user_credentials';

  static final ValueNotifier<RegisteredUser?> currentUserNotifier =
      ValueNotifier<RegisteredUser?>(null);

  static Future<void> init() async {
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(_boxName);
    }
    if (!Hive.isBoxOpen(_credBoxName)) {
      await Hive.openBox(_credBoxName);
    }
    await _loadCurrentUser();
  }

  static Future<void> _loadCurrentUser() async {
    final box = Hive.box(_boxName);
    final currentId = box.get(_currentUserIdKey) as String?;
    if (currentId == null || currentId.isEmpty) {
      currentUserNotifier.value = null;
      return;
    }
    final users = await UserRegistryService.readAll();
    currentUserNotifier.value = users.where((u) => u.id == currentId).firstOrNull;
  }

  static Future<String?> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    final u = username.trim();
    final e = email.trim().toLowerCase();
    if (u.isEmpty) return 'username_required';
    if (e.isEmpty || !e.contains('@')) return 'email_invalid';
    if (password.length < 6) return 'password_too_short';

    final existing = await UserRegistryService.findByEmail(e);
    if (existing != null) return 'email_already_registered';

    final salt = _randomSalt();
    final hash = _hashPassword(password: password, salt: salt);
    final id = const Uuid().v4();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final user = RegisteredUser(
      id: id,
      username: u,
      email: e,
      createdAtMs: nowMs,
      syncedAtMs: null,
    );
    await UserRegistryService.upsert(user);
    await Hive.box(_credBoxName).put(
      id,
      <String, String>{'salt': salt, 'hash': hash},
    );

    await Hive.box(_boxName).put(_currentUserIdKey, id);
    currentUserNotifier.value = user;
    return null;
  }

  static Future<String?> signIn({
    String? email,
    String? username,
    required String password,
  }) async {
    final e = (email ?? '').trim().toLowerCase();
    final u = (username ?? '').trim();
    if (e.isEmpty && u.isEmpty) return 'email_or_username_required';
    if (e.isNotEmpty && !e.contains('@')) return 'email_invalid';
    if (password.isEmpty) return 'password_required';

    final user = e.isNotEmpty
        ? await UserRegistryService.findByEmail(e)
        : await UserRegistryService.findByUsername(u);
    if (user == null) return 'user_not_found';

    final raw = Hive.box(_credBoxName).get(user.id);
    if (raw is! Map) return 'credentials_missing';
    final salt = raw['salt'] as String?;
    final expectedHash = raw['hash'] as String?;
    if (salt == null || expectedHash == null) return 'credentials_missing';

    final hash = _hashPassword(password: password, salt: salt);
    if (hash != expectedHash) return 'wrong_password';

    await Hive.box(_boxName).put(_currentUserIdKey, user.id);
    currentUserNotifier.value = user;
    return null;
  }

  static Future<void> signOut() async {
    await Hive.box(_boxName).delete(_currentUserIdKey);
    currentUserNotifier.value = null;
  }

  static String _randomSalt() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hashPassword({required String password, required String salt}) {
    final bytes = utf8.encode('$salt|$password');
    return sha256.convert(bytes).toString();
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
