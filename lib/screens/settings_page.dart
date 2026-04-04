import 'package:flutter/material.dart';

import '../services/language_service.dart';
import '../services/person_store.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../services/theme_service.dart';
import '../utils/app_localizations.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(t.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(
            title: t.language,
            child: ValueListenableBuilder<Locale>(
              valueListenable: LanguageService.localeNotifier,
              builder: (context, locale, child) {
                return DropdownButtonFormField<Locale>(
                  initialValue: locale,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: t.language,
                  ),
                  items: LanguageService.supportedLocales
                      .map(
                        (loc) => DropdownMenuItem<Locale>(
                          value: loc,
                          child: Text(_languageName(loc.languageCode, t)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      LanguageService.setLocale(value);
                    }
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _Section(
            title: t.appearance,
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeService.themeModeNotifier,
              builder: (context, mode, child) {
                return DropdownButtonFormField<ThemeMode>(
                  initialValue: mode,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: t.appearance,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: ThemeMode.system,
                      child: Text(t.themeSystem),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.light,
                      child: Text(t.themeLight),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.dark,
                      child: Text(t.themeDark),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      ThemeService.setThemeMode(value);
                    }
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _Section(
            title: t.notificationTimes,
            child: ValueListenableBuilder<List<int>>(
              valueListenable: SettingsService.notificationHoursNotifier,
              builder: (context, hours, child) {
                final safeHours = hours.isNotEmpty
                    ? hours
                    : SettingsService.defaultNotificationHours;
                return Column(
                  children: List.generate(3, (index) {
                    final hour = index < safeHours.length
                        ? safeHours[index]
                        : SettingsService.defaultNotificationHours[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        child: Text('${index + 1}'),
                      ),
                      title: Text(t.timeSlot(index + 1)),
                      subtitle: Text(_formatHour(hour)),
                      trailing: const Icon(Icons.schedule),
                      onTap: () => _pickHour(context, index, hour),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _languageName(String code, AppLocalizations t) {
    switch (code) {
      case 'ru':
        return t.languageRussian;
      case 'tk':
        return t.languageTurkmen;
      case 'en':
      default:
        return t.languageEnglish;
    }
  }
}

String _formatHour(int hour) {
  final h = hour.clamp(0, 23);
  final label = h.toString().padLeft(2, '0');
  return '$label:00';
}

Future<void> _pickHour(
  BuildContext context,
  int slotIndex,
  int initialHour,
) async {
  final time = TimeOfDay(hour: initialHour, minute: 0);
  final picked = await showTimePicker(
    context: context,
    initialTime: time,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child ?? const SizedBox.shrink(),
    ),
  );
  if (picked == null) return;

  SettingsService.setNotificationHourAt(slotIndex, picked.hour);
  await PersonStore.ensureOpen();
  await NotificationService.instance.rescheduleAll(PersonStore.getAll());
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
