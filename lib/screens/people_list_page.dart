import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../models/person.dart';
import '../services/action_launcher.dart';
import '../services/notification_service.dart';
import '../services/person_store.dart';
import '../services/theme_service.dart';
import '../utils/messages.dart';
import 'add_person_page.dart';

enum _SortOption { name, createdAt, upcomingBirthday }

class PeopleListPage extends StatefulWidget {
  const PeopleListPage({super.key});

  @override
  State<PeopleListPage> createState() => _PeopleListPageState();
}

class _PeopleListPageState extends State<PeopleListPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _SortOption _sort = _SortOption.name;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ýazga alnan adamlar'),
        actions: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeService.themeModeNotifier,
            builder: (_, mode, __) {
              final isDark = mode == ThemeMode.dark;
              return IconButton(
                tooltip: isDark ? 'Açyk tema' : 'Garaňky tema',
                onPressed: ThemeService.toggleTheme,
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: PersonStore.ensureOpen(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Text('Adamlar ýüklenmedi. Täzeden synanyşyň.'),
            );
          }

          return ValueListenableBuilder(
            valueListenable: Hive.box(PersonStore.boxName).listenable(),
            builder: (context, Box box, _) {
              final allPeople = PersonStore.getAll();
              final stats = _buildStats(allPeople);
              final filtered = _applySearch(allPeople, _query);
              final people = _applySort(filtered, _sort);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                    child: _buildStatsRow(stats),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: _buildSearchAndSort(),
                  ),
                  Expanded(
                    child: people.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.people_outline, size: 48),
                                  SizedBox(height: 12),
                                  Text(
                                    'Gözleg boýunça adam tapylmady.',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text('Başga söz bilen synanyşyň.'),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: people.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final person = people[index];
                              final birthday =
                                  DateFormat.yMMMMd().format(person.birthday);
                              final now = DateTime.now();
                              final daysUntil =
                                  _daysUntilBirthday(person.birthday, now);
                              final age = _calculateAge(person.birthday, now);
                              final daysLabel = _daysUntilLabel(daysUntil);
                              final tint = _proximityTint(daysUntil, context);
                              return Dismissible(
                                key: ValueKey(person.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  color: Colors.red.shade400,
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Icon(Icons.delete, color: Colors.white),
                                      SizedBox(width: 8),
                                      Text(
                                        'Poz',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                onDismissed: (_) async {
                                  await _deletePerson(person);
                                },
                                child: Card(
                                  color: tint,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    leading: CircleAvatar(
                                      backgroundColor: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                      foregroundColor: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                      child: Text(
                                        person.name.isNotEmpty
                                            ? person.name[0].toUpperCase()
                                            : '?',
                                      ),
                                    ),
                                    title: Text(
                                      person.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: _PersonMeta(
                                      relationship: person.safeRelationship,
                                      birthdayLabel: birthday,
                                      ageLabel: '$age ýaş',
                                      daysUntilLabel: daysLabel,
                                    ),
                                    trailing: Wrap(
                                      spacing: 6,
                                      children: [
                                        IconButton.filledTonal(
                                          tooltip: 'Üýtget',
                                          icon: const Icon(Icons.edit_outlined),
                                          onPressed: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) => AddPersonPage(
                                                  person: person,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        IconButton.filledTonal(
                                          tooltip: 'Jaň et',
                                          icon: const Icon(Icons.call),
                                          onPressed: person.actionCall
                                              ? () => launchCall(person.phone)
                                              : null,
                                        ),
                                        IconButton.filledTonal(
                                          tooltip: 'Habar iber',
                                          icon: const Icon(Icons.message),
                                          onPressed: person.actionMessage
                                              ? () => launchSms(
                                                    person.phone,
                                                    buildBirthdaySms(person),
                                                  )
                                              : null,
                                        ),
                                        IconButton.filledTonal(
                                          tooltip: 'Poz',
                                          icon: const Icon(Icons.delete_outline),
                                          onPressed: () => _confirmDelete(person),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(Person person) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Pozmak?'),
            content: Text(
              '${person.name} maglumatlaryny pozmak isleýärsiňizmi?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Goýbolsun'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Poz'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;
    await _deletePerson(person);
  }

  Future<void> _deletePerson(Person person) async {
    await NotificationService.instance.cancelForPerson(person);
    await PersonStore.delete(person.id);
  }

  Color _proximityTint(int daysUntil, BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (daysUntil == 0) return scheme.errorContainer;
    if (daysUntil <= 7) return scheme.primaryContainer;
    if (daysUntil <= 30) return scheme.secondaryContainer;
    return scheme.surfaceContainerHighest;
  }

  Map<String, int> _buildStats(List<Person> people) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endOfWeek = today.add(Duration(days: 7 - today.weekday));
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    var todayCount = 0;
    var weekCount = 0;
    var monthCount = 0;

    for (final person in people) {
      final nextBirthday = _nextBirthdayDate(person.birthday, now);
      if (_isSameDate(nextBirthday, today)) {
        todayCount += 1;
      }
      if (!nextBirthday.isAfter(endOfWeek)) {
        weekCount += 1;
      }
      if (!nextBirthday.isAfter(endOfMonth)) {
        monthCount += 1;
      }
    }

    return {
      'Şu gün': todayCount,
      'Şu hepde': weekCount,
      'Şu aý': monthCount,
      'Jemi': people.length,
    };
  }

  Widget _buildStatsRow(Map<String, int> stats) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: stats.entries
          .map((entry) => _StatCard(label: entry.key, value: entry.value))
          .toList(),
    );
  }

  Widget _buildSearchAndSort() {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() {
                _query = value;
              }),
              decoration: InputDecoration(
                labelText: 'Gözle',
                hintText: 'Ady ýa-da telefon belgisi',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Arassala',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                          });
                        },
                      ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<_SortOption>(
              value: _sort,
              decoration: const InputDecoration(
                labelText: 'Tertipleme',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.sort),
              ),
              items: const [
                DropdownMenuItem(
                  value: _SortOption.name,
                  child: Text('Ada görä'),
                ),
                DropdownMenuItem(
                  value: _SortOption.createdAt,
                  child: Text('Goşulan senesine görä'),
                ),
                DropdownMenuItem(
                  value: _SortOption.upcomingBirthday,
                  child: Text('Doglan güni ýakynlygyna görä'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _sort = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  List<Person> _applySearch(List<Person> people, String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return List<Person>.from(people);
    return people
        .where((person) =>
            person.name.toLowerCase().contains(trimmed) ||
            person.phone.contains(trimmed))
        .toList();
  }

  List<Person> _applySort(List<Person> people, _SortOption sort) {
    final sorted = List<Person>.from(people);
    switch (sort) {
      case _SortOption.name:
        sorted.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        break;
      case _SortOption.createdAt:
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case _SortOption.upcomingBirthday:
        final now = DateTime.now();
        sorted.sort(
          (a, b) => _daysUntilBirthday(a.birthday, now)
              .compareTo(_daysUntilBirthday(b.birthday, now)),
        );
        break;
    }
    return sorted;
  }

  int _daysUntilBirthday(DateTime birthday, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final candidate = _nextBirthdayDate(birthday, now);
    return candidate.difference(today).inDays;
  }

  DateTime _nextBirthdayDate(DateTime birthday, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    var candidate = _safeDate(now.year, birthday.month, birthday.day);
    if (candidate.isBefore(today)) {
      candidate = _safeDate(now.year + 1, birthday.month, birthday.day);
    }
    return candidate;
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  DateTime _safeDate(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    final safeDay = day <= lastDay ? day : lastDay;
    return DateTime(year, month, safeDay);
  }

  int _calculateAge(DateTime birthday, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final thisYearBirthday = _safeDate(now.year, birthday.month, birthday.day);
    var age = now.year - birthday.year;
    if (thisYearBirthday.isAfter(today)) {
      age -= 1;
    }
    return age < 0 ? 0 : age;
  }

  String _daysUntilLabel(int daysUntil) {
    if (daysUntil == 0) {
      return 'Şu gün';
    }
    if (daysUntil == 1) {
      return '1 gün galdy';
    }
    return '$daysUntil gün galdy';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
  });

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 40) / 2,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value.toString(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonMeta extends StatelessWidget {
  const _PersonMeta({
    required this.relationship,
    required this.birthdayLabel,
    required this.ageLabel,
    required this.daysUntilLabel,
  });

  final String relationship;
  final String birthdayLabel;
  final String ageLabel;
  final String daysUntilLabel;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MetaItem(
                icon: Icons.group_outlined,
                label: relationship,
                color: color,
              ),
              _MetaItem(
                icon: Icons.calendar_month,
                label: birthdayLabel,
                color: color,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MetaItem(
                icon: Icons.timelapse_outlined,
                label: daysUntilLabel,
                color: color,
              ),
              _MetaItem(
                icon: Icons.cake_outlined,
                label: ageLabel,
                color: color,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(color: color),
        ),
      ],
    );
  }
}
