import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../models/person.dart';
import '../services/action_launcher.dart';
import '../services/notification_service.dart';
import '../services/person_store.dart';
import '../services/trusted_time_service.dart';
import '../services/widget_service.dart';
import '../utils/app_localizations.dart';
import '../utils/messages.dart';
import '../utils/occasion_utils.dart';
import '../utils/relationship_utils.dart';
import 'add_person_page.dart';
import 'settings_page.dart';

enum _SortOption { name, createdAt, upcomingBirthday }

class PeopleListPage extends StatefulWidget {
  const PeopleListPage({super.key});

  @override
  State<PeopleListPage> createState() => _PeopleListPageState();
}

class _PeopleListPageState extends State<PeopleListPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';
  _SortOption _sort = _SortOption.name;

  @override
  void dispose() {
    _searchFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final dateLocale = DateFormat.localeExists(locale.toLanguageTag())
        ? locale.toLanguageTag()
        : 'en';

    return Scaffold(
      appBar: AppBar(
        title: Text(t.peopleListTitle),
        actions: [
          IconButton(
            tooltip: t.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsPage()),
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
            return Center(
              child: Text(t.peopleLoadError),
            );
          }

          return ValueListenableBuilder(
            valueListenable: Hive.box(PersonStore.boxName).listenable(),
            builder: (context, Box box, _) {
              return ValueListenableBuilder<DateTime>(
                valueListenable: TrustedTimeService.nowNotifier,
                builder: (context, now, _) {
                  final allPeople = PersonStore.getAll();
                  final stats = _buildStats(allPeople, t, now: now);
                  final filtered = _applySearch(allPeople, _query);
                  final people = _applySort(filtered, _sort, now: now);

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                        child: _buildStatsRow(stats),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: _buildSearchAndSort(t),
                      ),
                      Expanded(
                        child: people.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.people_outline, size: 48),
                                      const SizedBox(height: 12),
                                      Text(
                                        t.noPeopleFound,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(t.tryAnotherKeyword),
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
                                  final birthday = DateFormat.yMMMMd(
                                    dateLocale,
                                  ).format(person.birthday);
                                  final daysUntil =
                                      _daysUntilBirthday(person.birthday, now);
                                  final age = _calculateAge(person.birthday, now);
                                  final daysLabel = t.daysUntilLabel(daysUntil);
                                  final tint =
                                      _proximityTint(daysUntil, context);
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
                                        children: [
                                          const Icon(Icons.delete,
                                              color: Colors.white),
                                          const SizedBox(width: 8),
                                          Text(
                                            t.delete,
                                            style: const TextStyle(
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
                                        contentPadding:
                                            const EdgeInsets.symmetric(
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
                                        title: _HighlightedText(
                                          text: person.name,
                                          query: _query,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: _PersonMeta(
                                          relationship:
                                              RelationshipUtils.label(
                                            person.relationshipKey,
                                            t,
                                          ),
                                          occasionLabel: OccasionUtils.label(
                                            person.occasion,
                                            t,
                                          ),
                                          occasionKey: person.occasion,
                                          birthdayLabel: birthday,
                                          ageLabel: t.ageLabel(age),
                                          daysUntilLabel: daysLabel,
                                          phoneLabel: _query.trim().isEmpty
                                              ? null
                                              : person.phone,
                                          query: _query,
                                        ),
                                        trailing: Wrap(
                                          spacing: 6,
                                          children: [
                                            IconButton.filledTonal(
                                              tooltip: t.edit,
                                              icon: const Icon(
                                                  Icons.edit_outlined),
                                              onPressed: () {
                                                Navigator.of(context).push(
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        AddPersonPage(
                                                      person: person,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                            IconButton.filledTonal(
                                              tooltip: t.call,
                                              icon: const Icon(Icons.call),
                                              onPressed: person.actionCall
                                                  ? () =>
                                                      launchCall(person.phone)
                                                  : null,
                                            ),
                                            IconButton.filledTonal(
                                              tooltip: t.sendMessage,
                                              icon: const Icon(Icons.message),
                                              onPressed: person.actionMessage
                                                  ? () => launchSms(
                                                        person.phone,
                                                        buildOccasionSms(
                                                          person,
                                                          locale: locale,
                                                        ),
                                                      )
                                                  : null,
                                            ),
                                            IconButton.filledTonal(
                                              tooltip: t.delete,
                                              icon: const Icon(
                                                  Icons.delete_outline),
                                              onPressed: () => _confirmDelete(
                                                person,
                                                t,
                                              ),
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
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(Person person, AppLocalizations t) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(t.deleteQuestion),
            content: Text(t.deleteConfirm(person.name)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(t.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(t.delete),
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
    await WidgetService.updateUpcomingWidget();
  }

  Color _proximityTint(int daysUntil, BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (daysUntil == 0) return scheme.errorContainer;
    if (daysUntil <= 7) return scheme.primaryContainer;
    if (daysUntil <= 30) return scheme.secondaryContainer;
    return scheme.surfaceContainerHighest;
  }

  Map<String, int> _buildStats(
    List<Person> people,
    AppLocalizations t, {
    required DateTime now,
  }) {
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
      t.statToday: todayCount,
      t.statWeek: weekCount,
      t.statMonth: monthCount,
      t.statTotal: people.length,
    };
  }

  Widget _buildStatsRow(Map<String, int> stats) {
    final iconMap = {
      AppLocalizations.of(context).statToday: Icons.wb_sunny_outlined,
      AppLocalizations.of(context).statWeek: Icons.view_week_outlined,
      AppLocalizations.of(context).statMonth: Icons.calendar_month_outlined,
      AppLocalizations.of(context).statTotal: Icons.people_outline,
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: stats.entries.map((entry) {
        final icon = iconMap[entry.key] ?? Icons.leaderboard_outlined;
        return _StatCard(label: entry.key, value: entry.value, icon: icon);
      }).toList(),
    );
  }

  Widget _buildSearchAndSort(AppLocalizations t) {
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
              focusNode: _searchFocus,
              autofocus: true,
              onChanged: (value) => setState(() {
                _query = value;
              }),
              decoration: InputDecoration(
                labelText: t.search,
                hintText: t.searchHint,
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: t.clear,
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
              initialValue: _sort,
              decoration: InputDecoration(
                labelText: t.sort,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.sort),
              ),
              items: [
                DropdownMenuItem(
                  value: _SortOption.name,
                  child: Text(t.sortByName),
                ),
                DropdownMenuItem(
                  value: _SortOption.createdAt,
                  child: Text(t.sortByCreated),
                ),
                DropdownMenuItem(
                  value: _SortOption.upcomingBirthday,
                  child: Text(t.sortByUpcoming),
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

  List<Person> _applySort(
    List<Person> people,
    _SortOption sort, {
    required DateTime now,
  }) {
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
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final int value;
  final IconData icon;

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
            Row(
              children: [
                Icon(icon,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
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
    required this.occasionLabel,
    required this.occasionKey,
    required this.birthdayLabel,
    required this.ageLabel,
    required this.daysUntilLabel,
    required this.query,
    this.phoneLabel,
  });

  final String relationship;
  final String occasionLabel;
  final String occasionKey;
  final String birthdayLabel;
  final String ageLabel;
  final String daysUntilLabel;
  final String? phoneLabel;
  final String query;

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
                icon: OccasionUtils.icon(occasionKey),
                child: Text(occasionLabel, style: TextStyle(color: color)),
              ),
              _MetaItem(
                icon: Icons.group_outlined,
                child: Text(relationship, style: TextStyle(color: color)),
              ),
              _MetaItem(
                icon: Icons.calendar_month,
                child: Text(birthdayLabel, style: TextStyle(color: color)),
              ),
              if (phoneLabel != null && phoneLabel!.isNotEmpty)
                _MetaItem(
                  icon: Icons.phone,
                  child: _HighlightedText(
                    text: phoneLabel!,
                    query: query,
                    style: TextStyle(color: color),
                  ),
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
                child: Text(daysUntilLabel, style: TextStyle(color: color)),
              ),
              _MetaItem(
                icon: Icons.cake_outlined,
                child: Text(ageLabel, style: TextStyle(color: color)),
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
    required this.child,
  });

  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        child,
      ],
    );
  }
}

class _HighlightedText extends StatelessWidget {
  const _HighlightedText({
    required this.text,
    required this.query,
    this.style,
  });

  final String text;
  final String query;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return Text(text, style: style);
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = trimmed.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;
    while (true) {
      final index = lowerText.indexOf(lowerQuery, start);
      if (index < 0) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index)));
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + lowerQuery.length),
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = index + lowerQuery.length;
      if (start >= text.length) break;
    }

    return RichText(
      text: TextSpan(
        style: style ?? DefaultTextStyle.of(context).style,
        children: spans,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
