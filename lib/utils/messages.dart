import '../models/person.dart';

String buildBirthdayNotificationBody(Person person) {
  return 'Hello! Today your ${person.safeRelationship.toLowerCase()} ${person.name} has a birthday. Congratulate them!';
}

String buildBirthdaySms(Person person) {
  final rel = person.safeRelationship.trim().toLowerCase();
  if (rel == 'family') {
    return 'Happy Birthday, ${person.name}! So grateful to have you in our family. Wishing you love, health, and a beautiful year ahead.';
  }
  if (rel == 'colleague') {
    return 'Happy Birthday, ${person.name}! Wishing you a great day and a wonderful year ahead. Enjoy your special day!';
  }
  if (rel == 'friend') {
    return 'Happy Birthday, ${person.name}! Hope your day is full of fun, laughter, and all your favorite things.';
  }
  if (rel == 'other') {
    return 'Happy Birthday, ${person.name}! Wishing you a joyful day and a fantastic year ahead.';
  }
  return 'Happy Birthday, ${person.name}! Wishing you health, joy, and beautiful moments today and always.';
}

String buildReminderBody(Person person, {required String whenLabel}) {
  return "Reminder: ${person.name}'s birthday is $whenLabel.";
}
