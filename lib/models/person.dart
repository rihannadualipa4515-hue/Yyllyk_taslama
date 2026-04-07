import '../utils/relationship_utils.dart';

class Person {
  Person({
    required this.id,
    required this.name,
    required this.phone,
    required this.birthday,
    required this.occasion,
    required this.relationship,
    required this.actionCall,
    required this.actionMessage,
    required this.remindDayBefore,
    required this.remindHourBefore,
    this.customMessage,
    int? createdAt,
  }) : createdAt = createdAt ?? id;

  final int id;
  final String name;
  final String phone;
  final DateTime birthday;
  final String occasion;
  final String relationship;
  final bool actionCall;
  final bool actionMessage;
  final bool remindDayBefore;
  final bool remindHourBefore;
  final String? customMessage;
  final int createdAt;

  /// Normalized relationship key (friend/family/colleague/other) for translation.
  String get relationshipKey => RelationshipUtils.normalize(relationship);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'birthday': birthday.millisecondsSinceEpoch,
      'occasion': occasion,
      'relationship': relationship,
      'actionCall': actionCall,
      'actionMessage': actionMessage,
      'remindDayBefore': remindDayBefore,
      'remindHourBefore': remindHourBefore,
      'customMessage': customMessage,
      'createdAt': createdAt,
    };
  }

  static Person fromMap(Map<dynamic, dynamic> map) {
    int readInt(dynamic value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? fallback;
      return fallback;
    }

    final id = readInt(map['id']);
    return Person(
      id: id,
      name: (map['name'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      birthday: DateTime.fromMillisecondsSinceEpoch(
        readInt(map['birthday']),
      ),
      occasion: (map['occasion'] as String?) ?? 'birthday',
      relationship: (map['relationship'] as String?) ?? '',
      actionCall: (map['actionCall'] as bool?) ?? true,
      actionMessage: (map['actionMessage'] as bool?) ?? true,
      remindDayBefore: (map['remindDayBefore'] as bool?) ?? true,
      remindHourBefore: (map['remindHourBefore'] as bool?) ?? true,
      customMessage: (map['customMessage'] as String?) ?? (map['custom_message'] as String?),
      createdAt: readInt(map['createdAt'], fallback: id),
    );
  }

  String get safeRelationship {
    final key = relationshipKey;
    switch (key) {
      case RelationshipUtils.friend:
        return 'Dost';
      case RelationshipUtils.family:
        return 'Maşgala';
      case RelationshipUtils.colleague:
        return 'Işdeş';
      case RelationshipUtils.other:
        return 'Başga';
      default:
        return key;
    }
  }
}
