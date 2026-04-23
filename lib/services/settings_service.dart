import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

/// General app settings (notification time, etc.) persisted in the same
/// Hive box as theme/language for simplicity.
class SettingsService {
  SettingsService._();

  static const _boxName = 'settings';
  static const _notifHoursKey = 'notificationHours';
  static const _legacyNotifHourKey = 'notificationHour';
  static const _adminEmailKey = 'adminEmail';
  static const _adminSyncUrlKey = 'adminSyncUrl';
  static const _adminSyncEnabledKey = 'adminSyncEnabled';
  static bool _initialized = false;

  /// Default notification hours (09:00, 13:00, 18:00 local time).
  static const List<int> defaultNotificationHours = [9, 13, 18];

  static final ValueNotifier<List<int>> notificationHoursNotifier =
      ValueNotifier<List<int>>(defaultNotificationHours);

  static const String defaultAdminEmail = 'rihannadualipa4515@gmail.com';

  static final ValueNotifier<String> adminEmailNotifier =
      ValueNotifier<String>(defaultAdminEmail);

  static final ValueNotifier<String> adminSyncUrlNotifier =
      ValueNotifier<String>('');

  static final ValueNotifier<bool> adminSyncEnabledNotifier =
      ValueNotifier<bool>(true);

  static Future<void> init() async {
    if (_initialized && Hive.isBoxOpen(_boxName)) return;
    await Hive.openBox(_boxName);
    _initialized = true;

    final box = Hive.box(_boxName);

    final adminEmail = box.get(_adminEmailKey) as String?;
    if (adminEmail != null && adminEmail.trim().isNotEmpty) {
      adminEmailNotifier.value = adminEmail.trim();
    }
    final syncUrl = box.get(_adminSyncUrlKey) as String?;
    if (syncUrl != null) {
      adminSyncUrlNotifier.value = syncUrl.trim();
    }
    final enabled = box.get(_adminSyncEnabledKey);
    if (enabled is bool) {
      adminSyncEnabledNotifier.value = enabled;
    }

    final storedList = box.get(_notifHoursKey);
    if (storedList is List) {
      final parsed = storedList
          .whereType<int>()
          .where((h) => h >= 0 && h <= 23)
          .toList();
      if (parsed.isNotEmpty) {
        notificationHoursNotifier.value = _normalize(parsed);
        return;
      }
    }

    // Legacy single-hour setting; fan it out across 3 slots to keep behavior.
    final legacyHour = box.get(_legacyNotifHourKey) as int?;
    if (legacyHour != null && legacyHour >= 0 && legacyHour <= 23) {
      notificationHoursNotifier.value = _normalize([
        legacyHour,
        (legacyHour + 2).clamp(0, 23),
        (legacyHour + 4).clamp(0, 23),
      ]);
      await box.delete(_legacyNotifHourKey);
      await box.put(_notifHoursKey, notificationHoursNotifier.value);
      return;
    }

    // Fall back to defaults.
    notificationHoursNotifier.value = defaultNotificationHours;
  }

  static void setAdminEmail(String email) {
    final value = email.trim();
    adminEmailNotifier.value = value.isEmpty ? defaultAdminEmail : value;
    if (Hive.isBoxOpen(_boxName)) {
      Hive.box(_boxName).put(_adminEmailKey, adminEmailNotifier.value);
    }
  }

  static void setAdminSyncUrl(String url) {
    adminSyncUrlNotifier.value = url.trim();
    if (Hive.isBoxOpen(_boxName)) {
      Hive.box(_boxName).put(_adminSyncUrlKey, adminSyncUrlNotifier.value);
    }
  }

  static void setAdminSyncEnabled(bool enabled) {
    adminSyncEnabledNotifier.value = enabled;
    if (Hive.isBoxOpen(_boxName)) {
      Hive.box(_boxName).put(_adminSyncEnabledKey, enabled);
    }
  }

  static void setNotificationHours(List<int> hours) {
    final normalized = _normalize(hours);
    notificationHoursNotifier.value = normalized;
    if (Hive.isBoxOpen(_boxName)) {
      Hive.box(_boxName).put(_notifHoursKey, normalized);
    }
  }

  static void setNotificationHourAt(int index, int hour) {
    final clamped = hour.clamp(0, 23);
    final current = List<int>.from(notificationHoursNotifier.value);
    while (current.length < 3) {
      current.add(defaultNotificationHours[current.length]);
    }
    if (index >= 0 && index < current.length) {
      current[index] = clamped;
      setNotificationHours(current);
    }
  }

  static List<int> _normalize(List<int> hours) {
    final uniqueSorted = hours.map((h) => h.clamp(0, 23)).toSet().toList()
      ..sort();
    if (uniqueSorted.length >= 3) {
      return uniqueSorted.sublist(0, 3);
    }
    final padded = [...uniqueSorted];
    for (var i = padded.length; i < 3; i++) {
      padded.add(defaultNotificationHours[i]);
    }
    return padded;
  }
}
