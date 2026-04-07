import 'package:flutter/material.dart';

import 'app_localizations.dart';

class OccasionUtils {
  static const birthday = 'birthday';
  static const anniversary = 'anniversary';
  static const wedding = 'wedding';
  static const holiday = 'holiday';

  static const baseKeys = <String>[
    birthday,
    anniversary,
    wedding,
    holiday,
  ];

  static String label(String key, AppLocalizations t) {
    switch (key) {
      case anniversary:
        return t.occasionAnniversary;
      case wedding:
        return t.occasionWedding;
      case holiday:
        return t.occasionHoliday;
      case birthday:
      default:
        return t.occasionBirthday;
    }
  }

  static IconData icon(String key) {
    switch (key) {
      case anniversary:
        return Icons.favorite;
      case wedding:
        return Icons.celebration;
      case holiday:
        return Icons.beach_access;
      case birthday:
      default:
        return Icons.cake_outlined;
    }
  }
}
