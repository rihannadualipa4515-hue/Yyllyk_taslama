import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/person.dart' as model;
import '../services/language_service.dart';
import '../utils/app_localizations.dart';
import '../utils/messages.dart';
import 'action_launcher.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'birthday_reminders';

  static const int _baseHour = 9;
  static const int _baseMinute = 0;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    if (!_notificationsSupported) {
      _initialized = true;
      return;
    }
    await _configureLocalTimeZone();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> scheduleForPerson(model.Person person) async {
    if (!_notificationsSupported) return;
    await init();
    await cancelForPerson(person);

    final locale = LanguageService.localeNotifier.value;
    final t = AppLocalizations.fromLocale(locale);

    final nextDate = _nextBirthdayDate(person.birthday, DateTime.now());
    final baseTime = DateTime(
      nextDate.year,
      nextDate.month,
      nextDate.day,
      _baseHour,
      _baseMinute,
    );

    final payload = jsonEncode({
      'id': person.id,
      'name': person.name,
      'phone': person.phone,
      'relationship': person.relationship,
      'customMessage': person.customMessage,
    });

    final actions = <AndroidNotificationAction>[];
    if (person.actionCall) {
      actions.add(AndroidNotificationAction('call', t.call));
    }
    if (person.actionMessage) {
      actions.add(AndroidNotificationAction('message', t.sendMessage));
    }

    final channelName = t.notificationChannelName;
    final channelDesc = t.notificationChannelDescription;

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        channelName,
        channelDescription: channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        actions: actions,
      ),
    );

    await _scheduleIfFuture(
      id: _notificationId(person, 0),
      when: baseTime,
      title: t.notificationTodayTitle,
      body: buildBirthdayNotificationBody(person, locale: locale),
      details: details,
      payload: payload,
    );

    if (person.remindDayBefore) {
      await _scheduleIfFuture(
        id: _notificationId(person, 1),
        when: baseTime.subtract(const Duration(days: 1)),
        title: t.notificationReminderTitle,
        body: buildReminderBody(
          person,
          whenLabel: t.whenTomorrow,
          locale: locale,
        ),
        details: details,
        payload: payload,
      );
    }

    if (person.remindHourBefore) {
      await _scheduleIfFuture(
        id: _notificationId(person, 2),
        when: baseTime.subtract(const Duration(hours: 1)),
        title: t.notificationReminderTitle,
        body: buildReminderBody(
          person,
          whenLabel: t.whenInHour,
          locale: locale,
        ),
        details: details,
        payload: payload,
      );
    }
  }

  Future<void> cancelForPerson(model.Person person) async {
    if (!_notificationsSupported) return;
    await init();
    await _plugin.cancel(id: _notificationId(person, 0));
    await _plugin.cancel(id: _notificationId(person, 1));
    await _plugin.cancel(id: _notificationId(person, 2));
  }

  Future<void> rescheduleAll(Iterable<model.Person> people) async {
    if (!_notificationsSupported) return;
    for (final person in people) {
      await scheduleForPerson(person);
    }
  }

  int _notificationId(model.Person person, int offset) {
    return person.id * 10 + offset;
  }

  Future<void> _configureLocalTimeZone() async {
    tz.initializeTimeZones();
    final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneInfo.identifier));
  }

  DateTime _nextBirthdayDate(DateTime birthday, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    var year = now.year;
    var candidate = _safeDate(year, birthday.month, birthday.day);
    if (candidate.isBefore(today)) {
      year += 1;
      candidate = _safeDate(year, birthday.month, birthday.day);
    }
    return candidate;
  }

  DateTime _safeDate(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    final safeDay = day <= lastDay ? day : lastDay;
    return DateTime(year, month, safeDay);
  }

  Future<void> _scheduleIfFuture({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required NotificationDetails details,
    required String payload,
  }) async {
    final now = DateTime.now();
    if (!when.isAfter(now)) {
      return;
    }

    final tzTime = tz.TZDateTime.from(when, tz.local);
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzTime,
      notificationDetails: details,
      payload: payload,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  void _handleNotificationResponse(NotificationResponse response) async {
    if (!_notificationsSupported) return;
    final payload = response.payload;
    if (payload == null || payload.isEmpty) {
      return;
    }

    final data = jsonDecode(payload) as Map<String, dynamic>;
    final phone = (data['phone'] as String?) ?? '';
    final name = (data['name'] as String?) ?? '';

    if (response.actionId == 'call') {
      if (phone.isNotEmpty) {
        await launchCall(phone);
      }
      return;
    }

    if (response.actionId == 'message') {
      if (phone.isNotEmpty) {
        final person = model.Person(
          id: data['id'] as int? ?? 0,
          name: name,
          phone: phone,
          birthday: DateTime.now(),
          relationship: (data['relationship'] as String?) ?? '',
          actionCall: true,
          actionMessage: true,
          remindDayBefore: true,
          remindHourBefore: true,
          customMessage: (data['customMessage'] as String?) ?? '',
        );
        final locale = LanguageService.localeNotifier.value;
        await launchSms(phone, buildBirthdaySms(person, locale: locale));
      }
      return;
    }
  }

  bool get _notificationsSupported {
    if (kIsWeb) return false;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return true;
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
        return false;
    }
  }
}
