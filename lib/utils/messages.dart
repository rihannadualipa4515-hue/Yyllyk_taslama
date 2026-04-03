import 'package:flutter/material.dart';

import '../models/person.dart';
import '../utils/app_localizations.dart';
import '../utils/relationship_utils.dart';

AppLocalizations _tForLocale(Locale locale) =>
    AppLocalizations.fromLocale(locale);

String buildBirthdayNotificationBody(
  Person person, {
  required Locale locale,
}) {
  final t = _tForLocale(locale);
  final rel = RelationshipUtils.label(person.relationshipKey, t).toLowerCase();
  return t.birthdayNotificationBody(rel, person.name);
}

String buildBirthdaySms(
  Person person, {
  required Locale locale,
}) {
  final t = _tForLocale(locale);
  final custom = person.customMessage?.trim();
  if (custom != null && custom.isNotEmpty) {
    // Simple variable replacement.
    return custom.replaceAll('{name}', person.name);
  }
  final key = RelationshipUtils.normalize(person.relationship);
  return t.birthdaySms(key, person.name);
}

String buildReminderBody(
  Person person, {
  required String whenLabel,
  required Locale locale,
}) {
  final t = _tForLocale(locale);
  return t.reminderBody(person.name, whenLabel);
}
