import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';

import '../services/notification_service.dart';
import '../services/person_store.dart';
import '../utils/app_localizations.dart';

/// Persists and exposes the currently selected UI language.
class LanguageService {
  LanguageService._();

  static const _boxName = 'settings';
  static const _languageKey = 'language';
  static bool _initialized = false;

  static final ValueNotifier<Locale> localeNotifier =
      ValueNotifier<Locale>(const Locale('tk'));

  static const supportedLocales = AppLocalizations.supportedLocales;

  static Future<void> init() async {
    if (_initialized && Hive.isBoxOpen(_boxName)) return;
    await Hive.openBox(_boxName);
    _initialized = true;

    final saved = Hive.box(_boxName).get(_languageKey) as String?;
    final stored = _stringToLocale(saved);
    if (stored != null) {
      localeNotifier.value = stored;
    }
    Intl.defaultLocale = localeNotifier.value.languageCode;
  }

  static void setLocale(Locale locale) {
    localeNotifier.value = locale;
    Intl.defaultLocale = locale.languageCode;
    if (Hive.isBoxOpen(_boxName)) {
      Hive.box(_boxName).put(_languageKey, _localeToString(locale));
    }
    // Update scheduled notifications to the chosen language.
    PersonStore.ensureOpen()
        .then((_) => NotificationService.instance
            .rescheduleAll(PersonStore.getAll()))
        .catchError((_) {});
  }

  static Locale? _stringToLocale(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split('-');
    if (parts.isEmpty) return null;
    if (parts.length == 1) return Locale(parts[0]);
    return Locale(parts[0], parts[1]);
  }

  static String _localeToString(Locale locale) {
    if (locale.countryCode == null || locale.countryCode!.isEmpty) {
      return locale.languageCode;
    }
    return '${locale.languageCode}-${locale.countryCode}';
  }
}
