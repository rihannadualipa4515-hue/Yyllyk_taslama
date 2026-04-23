import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/person.dart' as model;
import '../services/language_service.dart';
import '../services/settings_service.dart';
import '../services/trusted_time_service.dart';
import '../utils/app_localizations.dart';
import '../utils/messages.dart';
import 'action_launcher.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'birthday_reminders';

  static const int _baseMinute = 0;
  static const int _todaySlots = 3;
  static const int _offsetDayBefore = 90;
  static const int _offsetHourBefore = 91;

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
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    _initialized = true;
  }

  Future<void> scheduleForPerson(model.Person person) async {
    if (!_notificationsSupported) return;
    await init();
    await cancelForPerson(person);
    try {
      await TrustedTimeService.syncIfNeeded();
    } catch (_) {}

    final locale = LanguageService.localeNotifier.value;
    final t = AppLocalizations.fromLocale(locale);

    final trustedNow = TrustedTimeService.now();
    final nextDate = _nextBirthdayDate(person.birthday, trustedNow);
    final hours = SettingsService.notificationHoursNotifier.value;
    final todayHours = hours.isNotEmpty
        ? hours
        : SettingsService.defaultNotificationHours;

    final payloadBase = {
      'id': person.id,
      'name': person.name,
      'phone': person.phone,
      'occasion': person.occasion,
      'relationship': person.relationship,
      'customMessage': person.customMessage,
      'date': _dateKey(nextDate),
    };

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
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    // Up to three notifications during the birthday date.
    for (var i = 0; i < todayHours.length && i < _todaySlots; i++) {
      final when = DateTime(
        nextDate.year,
        nextDate.month,
        nextDate.day,
        todayHours[i],
        _baseMinute,
      );
      await _scheduleIfFuture(
        id: _notificationId(person, i),
        when: when,
        trustedNow: trustedNow,
        title: t.notificationTodayTitle,
        body: buildOccasionNotificationBody(person, locale: locale),
        details: details,
        payload: jsonEncode({...payloadBase, 'type': 'day-of', 'offset': i}),
      );
    }

    if (person.remindDayBefore) {
      final firstHour = todayHours.isNotEmpty
          ? todayHours.first
          : SettingsService.defaultNotificationHours.first;
      await _scheduleIfFuture(
        id: _notificationId(person, _offsetDayBefore),
        when: DateTime(
          nextDate.year,
          nextDate.month,
          nextDate.day,
          firstHour,
          _baseMinute,
        ).subtract(const Duration(days: 1)),
        trustedNow: trustedNow,
        title: t.notificationReminderTitle,
        body: buildReminderBody(
          person,
          whenLabel: t.whenTomorrow,
          locale: locale,
        ),
        details: details,
        payload: jsonEncode({
          ...payloadBase,
          'type': 'day-before',
          'offset': _offsetDayBefore,
        }),
      );
    }

    if (person.remindHourBefore) {
      final firstHour = todayHours.isNotEmpty
          ? todayHours.first
          : SettingsService.defaultNotificationHours.first;
      await _scheduleIfFuture(
        id: _notificationId(person, _offsetHourBefore),
        when: DateTime(
          nextDate.year,
          nextDate.month,
          nextDate.day,
          firstHour,
          _baseMinute,
        ).subtract(const Duration(hours: 1)),
        trustedNow: trustedNow,
        title: t.notificationReminderTitle,
        body: buildReminderBody(
          person,
          whenLabel: t.whenInHour,
          locale: locale,
        ),
        details: details,
        payload: jsonEncode({
          ...payloadBase,
          'type': 'hour-before',
          'offset': _offsetHourBefore,
        }),
      );
    }
  }

  Future<void> cancelForPerson(model.Person person) async {
    if (!_notificationsSupported) return;
    await init();
    // New scheme
    for (var i = 0; i < _todaySlots; i++) {
      await _plugin.cancel(id: _notificationId(person, i));
    }
    await _plugin.cancel(id: _notificationId(person, _offsetDayBefore));
    await _plugin.cancel(id: _notificationId(person, _offsetHourBefore));

    // Legacy single-slot IDs (personId * 10 + offset)
    await _plugin.cancel(id: person.id * 10 + 0);
    await _plugin.cancel(id: person.id * 10 + 1);
    await _plugin.cancel(id: person.id * 10 + 2);
  }

  Future<void> rescheduleAll(Iterable<model.Person> people) async {
    if (!_notificationsSupported) return;
    for (final person in people) {
      await scheduleForPerson(person);
    }
  }

  int _notificationId(model.Person person, int offset) {
    return person.id * 100 + offset;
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
    required DateTime trustedNow,
    required String title,
    required String body,
    required NotificationDetails details,
    required String payload,
  }) async {
    final duration = when.difference(trustedNow);
    if (duration <= Duration.zero) {
      return;
    }

    // Schedule relative to device clock to tolerate incorrect device calendar
    // date (as long as the clock ticks normally).
    final tzTime = tz.TZDateTime.now(tz.local).add(duration);
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: details,
        payload: payload,
        // Inexact scheduling avoids requiring SCHEDULE_EXACT_ALARM on Android 12+.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (error) {
      debugPrint('Failed to schedule notification id=$id at $when: $error');
      rethrow;
    }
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
    final personId = data['id'] as int? ?? 0;
    final offset = data['offset'] as int? ?? -1;
    final type = (data['type'] as String?) ?? 'day-of';

    if (response.actionId == 'call') {
      if (phone.isNotEmpty) {
        await launchCall(phone);
      }
      await _cancelRemainingDayOfNotifications(
        personId: personId,
        keepOffset: offset,
        type: type,
      );
      return;
    }

    if (response.actionId == 'message') {
      if (phone.isNotEmpty) {
        final person = model.Person(
          id: data['id'] as int? ?? 0,
          name: name,
          phone: phone,
          birthday: DateTime.now(),
          occasion: (data['occasion'] as String?) ?? 'birthday',
          relationship: (data['relationship'] as String?) ?? '',
          actionCall: true,
          actionMessage: true,
          remindDayBefore: true,
          remindHourBefore: true,
          customMessage: (data['customMessage'] as String?) ?? '',
        );
        final locale = LanguageService.localeNotifier.value;
        await launchSms(phone, buildOccasionSms(person, locale: locale));
      }
      await _cancelRemainingDayOfNotifications(
        personId: personId,
        keepOffset: offset,
        type: type,
      );
      return;
    }

    // Default tap on notification body.
    await _cancelRemainingDayOfNotifications(
      personId: personId,
      keepOffset: offset,
      type: type,
    );
  }

  Future<void> _cancelRemainingDayOfNotifications({
    required int personId,
    required int keepOffset,
    required String type,
  }) async {
    if (type != 'day-of') return;
    for (var i = 0; i < _todaySlots; i++) {
      if (i == keepOffset) continue;
      await _plugin.cancel(id: personId * 100 + i);
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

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
