import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'screens/add_person_page.dart';
import 'services/language_service.dart';
import 'services/notification_service.dart';
import 'services/person_store.dart';
import 'services/theme_service.dart';
import 'utils/app_localizations.dart';
import 'utils/fallback_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await PersonStore.init();
  await LanguageService.init();
  await initializeDateFormatting();
  await ThemeService.init();
  await NotificationService.instance.init();
  await NotificationService.instance.rescheduleAll(PersonStore.getAll());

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
                  seedColor: Colors.teal,
                  brightness: Brightness.light,
                ),
                useMaterial3: true,
              ),
              darkTheme: ThemeData(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: Colors.teal,
                  brightness: Brightness.dark,
                ),
                useMaterial3: true,
              ),
              themeMode: mode,
              home: const AddPersonPage(),
            );
          },
        );
      },
    );
  }
}
