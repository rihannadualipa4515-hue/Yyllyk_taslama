import 'package:flutter/material.dart';

import '../models/person.dart';
import '../utils/app_localizations.dart';
import '../utils/occasion_utils.dart';
import '../utils/relationship_utils.dart';

AppLocalizations _tForLocale(Locale locale) =>
    AppLocalizations.fromLocale(locale);

String buildOccasionNotificationBody(
  Person person, {
  required Locale locale,
}) {
  final t = _tForLocale(locale);
  if (person.occasion == OccasionUtils.birthday) {
    final rel =
        RelationshipUtils.label(person.relationshipKey, t).toLowerCase();
    return t.birthdayNotificationBody(rel, person.name);
  }
  final occasionLabel =
      OccasionUtils.label(person.occasion, t).toLowerCase();
  return t.occasionNotificationBody(occasionLabel, person.name);
}

String buildOccasionSms(
  Person person, {
  required Locale locale,
}) {
  final t = _tForLocale(locale);
  final custom = person.customMessage?.trim();
  if (custom != null && custom.isNotEmpty) {
    // Simple variable replacement.
    return custom.replaceAll('{name}', person.name);
  }
  final relKey = RelationshipUtils.normalize(person.relationship);
  if (person.occasion == OccasionUtils.birthday) {
    return t.birthdaySms(relKey, person.name);
  }
  return t.occasionSms(person.occasion, relKey, person.name);
}

String buildReminderBody(
  Person person, {
  required String whenLabel,
  required Locale locale,
}) {
  final t = _tForLocale(locale);
  final occasionLabel = OccasionUtils.label(person.occasion, t).toLowerCase();
  return t.reminderBody(person.name, whenLabel, occasionLabel);
}
