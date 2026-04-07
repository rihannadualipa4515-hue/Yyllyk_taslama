import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../models/person.dart';
import 'person_store.dart';

class WidgetService {
  static const _providerName = 'BirthdayReminderWidgetProvider';

  /// Ýaňy-ýakynda (7 gün) gelýän doglan günleri widget üçin taýýarlaýar.
  static Future<void> updateUpcomingWidget() async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }

    await PersonStore.ensureOpen();
    final people = PersonStore.getAll();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final upcoming = people
        .map((p) => _Upcoming(person: p, daysUntil: _daysUntil(p.birthday, today)))
        .where((u) => u.daysUntil <= 7)
        .toList()
      ..sort((a, b) => a.daysUntil.compareTo(b.daysUntil));

    // 3 sany setir görkezýäris.
    for (var i = 0; i < 3; i++) {
      final key = 'line$i';
      if (i < upcoming.length) {
        final item = upcoming[i];
        final formattedDate = DateFormat.MMMd().format(item.person.birthday);
        await HomeWidget.saveWidgetData<String>(
          key,
          '${item.person.name} • ${item.daysUntil} günde ($formattedDate)',
        );
      } else {
        await HomeWidget.saveWidgetData<String>(key, '');
      }
    }

    await HomeWidget.saveWidgetData<String>(
      'empty',
      upcoming.isEmpty ? 'Bu hepde meýilnama ýok' : '',
    );

    await HomeWidget.saveWidgetData<String>(
      'updatedAt',
      DateFormat('dd MMM, HH:mm').format(DateTime.now()),
    );

    await HomeWidget.updateWidget(
      name: _providerName,
      iOSName: _providerName, // iOS widgety ýok, emma parametr zerur.
    );
  }

  static int _daysUntil(DateTime birthday, DateTime today) {
    var candidate = DateTime(today.year, birthday.month, birthday.day);
    if (candidate.isBefore(today)) {
      candidate = DateTime(today.year + 1, birthday.month, birthday.day);
    }
    return candidate.difference(today).inDays;
  }
}

class _Upcoming {
  _Upcoming({required this.person, required this.daysUntil});
  final Person person;
  final int daysUntil;
}
