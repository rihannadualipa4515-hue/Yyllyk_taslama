import 'package:flutter/material.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';

import '../models/registered_user.dart';
import '../services/auth_service.dart';
import '../services/archive_bundle_service.dart';
import '../services/language_service.dart';
import '../services/person_store.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../services/theme_service.dart';
import '../services/call_stats_service.dart';
import '../services/call_log_archive_service.dart';
import '../services/sms_archive_service.dart';
import '../utils/app_localizations.dart';
import 'admin/admin_page.dart';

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
          const SizedBox(height: 12),
          _Section(
            title: 'Hasap',
            child: ValueListenableBuilder<RegisteredUser?>(
              valueListenable: AuthService.currentUserNotifier,
              builder: (context, user, _) {
                if (user == null) {
                  return const Text('Ulanyjy yok (sign in gerek).');
                }

                return Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.account_circle_outlined),
                      title: Text(user.username),
                      subtitle: Text(user.email),
                    ),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<String>(
                      valueListenable: SettingsService.adminEmailNotifier,
                      builder: (context, adminEmail, _) {
                        final isAdmin = user.email.trim().toLowerCase() ==
                            adminEmail.trim().toLowerCase();
                        return Column(
                          children: [
                            if (isAdmin)
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  icon: const Icon(Icons.admin_panel_settings),
                                  label: const Text('Admin panel'),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const AdminPage(),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            const SizedBox(height: 8),
                            if (isAdmin)
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.link),
                                  label: const Text('Admin Sync URL sazla'),
                                  onPressed: () => _editTextSetting(
                                    context,
                                    title: 'Admin Sync URL',
                                    initialValue:
                                        SettingsService.adminSyncUrlNotifier.value,
                                    hintText: 'https://example.com/api/users',
                                    onSave: SettingsService.setAdminSyncUrl,
                                  ),
                                ),
                              ),
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  SettingsService.adminSyncEnabledNotifier,
                              builder: (context, enabled, _) {
                                return SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text(
                                    'Internet bolsa hasap maglumaty admin-a ugrat',
                                  ),
                                  value: enabled,
                                  onChanged: SettingsService.setAdminSyncEnabled,
                                );
                              },
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.logout),
                        label: const Text('Sign out'),
                        onPressed: () async {
                          await AuthService.signOut();
                          if (!context.mounted) return;
                          Navigator.of(context).popUntil((r) => r.isFirst);
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Jan wagty statistikasy',
            child: Column(
              children: [
                ElevatedButton.icon(
              icon: const Icon(Icons.bar_chart),
              label: const Text('Ahli dowur boyunca gor'),
              onPressed: () async {
                Map<String, dynamic>? stats;
                try {
                  stats = await getAllTimeCallStats();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Näsazlyk: $e')),
                    );
                  }
                  return;
                }

                if (!context.mounted) return;

                if (stats == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Dine Android-de we jan log rugsady berilse isleyar.',
                      ),
                    ),
                  );
                  return;
                }

                final error = stats['error'];
                if (error is String && error.isNotEmpty) {
                  final msg = switch (error) {
                    'Web goldamaýar.' =>
                      'Bu funksiya web/desktopda islemeýar. Android telefonynda synanyşyň.',
                    'android_only' =>
                      'Bu funksiya diňe Android-de elýeterli.',
                    _ => 'Okamakda nasazlyk ýüze çykdy.: $error',
                  };
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg)),
                  );
                  return;
                }

                _showCallStatsDialog(context, stats);
              },
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.download),
              label: const Text('Jaňlary TXT görnüşde çykarmak'),
              onPressed: () async {
                final syncResult =
                    await CallLogArchiveService.syncWithSystemLog();
                if (!context.mounted) return;

                final syncError = syncResult['error'];
                if (syncError is String && syncError.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Synchr. mümkin däl: $syncError'),
                    ),
                  );
                  return;
                }

                final exportedPath =
                    await CallLogArchiveService.exportTxtFiles();
                if (!context.mounted) return;

                if (exportedPath == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Çykarmak üçin maglumat ýok.'),
                    ),
                  );
                  return;
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('TXT taýýar: $exportedPath')),
                );
              },
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.sms),
              label: const Text('SMS-lary TXT görnüşde çykarmak'),
              onPressed: () async {
                final syncResult = await SmsArchiveService.syncWithSystemSms();
                if (!context.mounted) return;

                final syncError = syncResult['error'];
                if (syncError is String && syncError.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Synchr. mümkin däl: $syncError'),
                    ),
                  );
                  return;
                }

                final exportedPath = await SmsArchiveService.exportTxtFiles();
                if (!context.mounted) return;

                if (exportedPath == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Çykarmak üçin maglumat ýok.'),
                    ),
                  );
                  return;
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'SMS TXT faýllary taýýar! \n"${exportedPath.replaceFirst(RegExp(r'.*/'), '')}" papkasynda.',
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.archive),
              label: const Text('Jaň + SMS arhiw (ZIP) taýýarlap paýlaşmak'),
              onPressed: () async {
                final result = await ArchiveBundleService.createAndZip();
                if (!context.mounted) return;

                final error = result['error'];
                if (error is String && error.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Arhiw taýýarlanyp bilmedi: $error')),
                  );
                  return;
                }

                final zipPath = result['zip'] as String?;
                if (zipPath == null || zipPath.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ZIP döredilmedi.')),
                  );
                  return;
                }

                final email = Email(
                  subject: 'Birthday reminder export',
                  recipients: const ['rihannadualipa4515@gmail.com'],
                  attachmentPaths: [zipPath],
                  isHTML: false,
                );
                try {
                  await FlutterEmailSender.send(email);
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Email acylyp bilmedi: $e')),
                  );
                }
              },
            ),
          ],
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

Future<void> _editTextSetting(
  BuildContext context, {
  required String title,
  required String initialValue,
  required void Function(String) onSave,
  String? hintText,
}) async {
  final controller = TextEditingController(text: initialValue);
  final saved = await showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: hintText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      );
    },
  );

  if (saved != null) {
    onSave(saved);
  }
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

void _showCallStatsDialog(
  BuildContext context,
  Map<String, dynamic> stats,
) {
  final contactsMap =
      (stats['contactsTalkTime'] as Map?)?.cast<String, int>() ?? {};
  final topContacts = contactsMap.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final minutes = (stats['totalTalkMinutes'] as num?)?.toStringAsFixed(1) ?? '0';
  final totalCalls = stats['totalCalls'] ?? 0;
  final totalIncoming = stats['totalIncoming'] ?? 0;
  final totalOutgoing = stats['totalOutgoing'] ?? 0;
  final totalMissed = stats['totalMissed'] ?? 0;

  List<Map<String, dynamic>> toList(String key) {
    final raw = stats[key];
    if (raw is List) {
      return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  final incomingList = toList('incomingList');
  final outgoingList = toList('outgoingList');
  final missedList = toList('missedList');

  DateTime safeDate(int ts) {
    if (ts <= 0) return DateTime.fromMillisecondsSinceEpoch(0);
    // call_log may return milliseconds or microseconds
    if (ts > 9999999999999) {
      return DateTime.fromMicrosecondsSinceEpoch(ts);
    }
    return DateTime.fromMillisecondsSinceEpoch(ts);
  }

  String formatDate(int ts) {
    final d = safeDate(ts);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  String formatDuration(int seconds) {
    if (seconds <= 0) return '-';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  Map<String, List<Map<String, dynamic>>> groupByContact(
    List<Map<String, dynamic>> list,
  ) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final item in list) {
      final name = (item['name'] as String?)?.trim() ?? '';
      final number = (item['number'] as String?)?.trim() ?? '';
      final key = name.isNotEmpty
          ? name
          : (number.isNotEmpty ? number : 'Belli dal');
      grouped.putIfAbsent(key, () => []).add(item);
    }
    return grouped;
  }

  Widget buildTable(List<Map<String, dynamic>> list, {required bool showDuration}) {
    final grouped = groupByContact(list);
    if (grouped.isEmpty) {
      return const Center(child: Text('Maglumat yok'));
    }

    return ListView(
      children: grouped.entries.map((entry) {
        final items = List<Map<String, dynamic>>.from(entry.value)
          ..sort(
            (a, b) => (b['timestamp'] ?? 0).compareTo(a['timestamp'] ?? 0),
          );
        final first = items.first;
        final number = (first['number'] as String?)?.trim() ?? '';

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.key + (number.isNotEmpty ? ' ($number)' : ''),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(1.2),
                  1: FlexColumnWidth(1.1),
                  2: FlexColumnWidth(0.9),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    children: [
                      _TableHeader('Sene & wagt'),
                      _TableHeader('Nomeri'),
                      _TableHeader(showDuration ? 'Wagt' : 'Status'),
                    ],
                  ),
                      ...items.map(
                        (item) => TableRow(
                          children: [
                            _TableCell(formatDate((item['timestamp'] ?? 0) as int)),
                            _TableCell(
                              ((item['number'] as String?)?.isNotEmpty ?? false)
                                  ? item['number'] as String
                                  : '—',
                            ),
                            _TableCell(
                              showDuration
                              ? formatDuration(
                                  (item['durationSeconds'] ?? 0) as int,
                                )
                              : 'Alynmadyk',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Jan statistikasy'),
        content: SizedBox(
          width: 540,
          child: DefaultTabController(
            length: 3,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Umumy gürleşilen wagt: $minutes minut'),
                Text('Jemi jaň sany: $totalCalls'),
                Text('Gelen jaňlar: $totalIncoming • Giden jaňlar: $totalOutgoing • Alynmadyk jaňlar: $totalMissed'),
                const SizedBox(height: 12),
                const Text(
                  'In kop gürleşilen 5 kontakt:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                ...topContacts.take(5).map((e) {
                  final mins = (e.value / 60).toStringAsFixed(1);
                  return Text('• ${e.key}: $mins minut');
                }),
                if (topContacts.isEmpty) const Text('Maglumat yok'),
                const SizedBox(height: 12),
                const TabBar(
                  isScrollable: false,
                  tabs: [
                    Tab(text: 'Gelen jaňlar'),
                    Tab(text: 'Giden jaňlar'),
                    Tab(text: 'Alynmadyk jaňlar'),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 360,
                  child: TabBarView(
                    children: [
                      buildTable(incomingList, showDuration: true),
                      buildTable(outgoingList, showDuration: true),
                      buildTable(missedList, showDuration: false),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Yap'),
          ),
        ],
      );
    },
  );
}

class _TableHeader extends StatelessWidget {
  const _TableHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

class _TableCell extends StatelessWidget {
  const _TableCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}
