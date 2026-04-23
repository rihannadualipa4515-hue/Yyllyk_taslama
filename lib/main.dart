import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'services/background_tasks.dart';
import 'services/language_service.dart';
import 'services/notification_service.dart';
import 'services/person_store.dart';
import 'services/settings_service.dart';
import 'services/theme_service.dart';
import 'services/trusted_time_service.dart';
import 'services/widget_service.dart';
import 'services/call_log_archive_service.dart';
import 'services/auth_service.dart';
import 'services/user_sync_service.dart';
import 'screens/auth/auth_gate.dart';
import 'utils/app_localizations.dart';
import 'utils/fallback_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await PersonStore.init();
  await LanguageService.init();
  await SettingsService.init();
  await AuthService.init();
  await initializeDateFormatting();
  await ThemeService.init();
  await TrustedTimeService.init();
  // Best-effort: try to get a trusted clock before scheduling reminders.
  try {
    await TrustedTimeService.syncIfNeeded(timeout: const Duration(seconds: 2));
  } catch (_) {}
  await NotificationService.instance.init();
  await NotificationService.instance.rescheduleAll(PersonStore.getAll());
  await WidgetService.updateUpcomingWidget();
  // Silent sync of call log archive (Android only). Ignored on other platforms.
  unawaited(CallLogArchiveService.syncInBackground());
  // Register periodic background sync (Android only).
  unawaited(scheduleCallLogSync());
  // Sync registered users when internet is available (if configured).
  unawaited(UserSyncService.init());

  runApp(const BirthdayReminderApp());
}

class BirthdayReminderApp extends StatelessWidget {
  const BirthdayReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.localeNotifier,
      builder: (context, locale, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeService.themeModeNotifier,
          builder: (context, mode, _) {
            return MaterialApp(
              onGenerateTitle: (context) =>
                  AppLocalizations.of(context).appTitle,
              locale: locale,
              supportedLocales: LanguageService.supportedLocales,
              localizationsDelegates: const [
                appLocalizationsDelegate,
                TkMaterialLocalizationsDelegate(),
                TkWidgetsLocalizationsDelegate(),
                TkCupertinoLocalizationsDelegate(),
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              localeResolutionCallback: (locale, supported) {
                if (locale == null) return supported.first;
                // If Flutter doesn't support tk, fall back to en for framework strings.
                final lang = locale.languageCode;
                if (LanguageService.supportedLocales
                    .any((l) => l.languageCode == lang)) {
                  return Locale(lang);
                }
                return supported.first;
              },
              theme: ThemeData(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: Colors.tealAccent.shade400,
                  brightness: Brightness.light,
                ),
                appBarTheme: const AppBarTheme(
                  centerTitle: false,
                  elevation: 0,
                  titleSpacing: 16,
                ),
                cardTheme: CardThemeData(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                useMaterial3: true,
              ),
              darkTheme: ThemeData(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: Colors.tealAccent.shade200,
                  brightness: Brightness.dark,
                ),
                appBarTheme: const AppBarTheme(
                  centerTitle: false,
                  elevation: 0,
                  titleSpacing: 16,
                ),
                cardTheme: CardThemeData(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                useMaterial3: true,
              ),
              themeMode: mode,
              home: const AuthGate(),
            );
          },
        );
      },
    );
  }
}
