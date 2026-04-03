import '../utils/app_localizations.dart';

/// Helpers to normalize and display relationship labels across languages.
class RelationshipUtils {
  static const friend = 'friend';
  static const family = 'family';
  static const colleague = 'colleague';
  static const other = 'other';

  static const List<String> baseKeys = [
    friend,
    family,
    colleague,
    other,
  ];

  /// Normalize any stored value to a canonical key we can translate.
  static String normalize(String value) {
    final v = value.trim().toLowerCase();
    if (v.isEmpty) return friend;

    if (v == friend ||
        v == 'dost' ||
        v == 'дост' ||
        v == 'друг' ||
        v == 'подруга') {
      return friend;
    }
    if (v == family ||
        v == 'maşgala' ||
        v == 'masgala' ||
        v == 'семья' ||
        v == 'rodina' ||
        v == 'родина' ||
        v == 'родственник' ||
        v == 'родственница') {
      return family;
    }
    if (v == colleague || v == 'işdeş' || v == 'işdas' || v == 'коллега') {
      return colleague;
    }
    if (v == other || v == 'başga' || v == 'другое' || v == 'прочее') {
      return other;
    }
    return v;
  }

  /// Returns a localized display label for the given relationship value.
  static String label(String value, AppLocalizations t) {
    final key = normalize(value);
    switch (key) {
      case friend:
        return t.relationshipFriend;
      case family:
        return t.relationshipFamily;
      case colleague:
        return t.relationshipColleague;
      case other:
        return t.relationshipOther;
      default:
        return value;
    }
  }
}
