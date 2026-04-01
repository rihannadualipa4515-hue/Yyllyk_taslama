class Person {
  Person({
    required this.id,
    required this.name,
    required this.phone,
    required this.birthday,
    required this.relationship,
    required this.actionCall,
    required this.actionMessage,
    required this.remindDayBefore,
    required this.remindHourBefore,
  });

  final int id;
  final String name;
  final String phone;
  final DateTime birthday;
  final String relationship;
  final bool actionCall;
  final bool actionMessage;
  final bool remindDayBefore;
  final bool remindHourBefore;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'birthday': birthday.millisecondsSinceEpoch,
      'relationship': relationship,
      'actionCall': actionCall,
      'actionMessage': actionMessage,
      'remindDayBefore': remindDayBefore,
      'remindHourBefore': remindHourBefore,
    };
  }

  static Person fromMap(Map<dynamic, dynamic> map) {
    int readInt(dynamic value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? fallback;
      return fallback;
    }

    return Person(
      id: readInt(map['id']),
      name: (map['name'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      birthday: DateTime.fromMillisecondsSinceEpoch(
        readInt(map['birthday']),
      ),
      relationship: (map['relationship'] as String?) ?? '',
      actionCall: (map['actionCall'] as bool?) ?? true,
      actionMessage: (map['actionMessage'] as bool?) ?? true,
      remindDayBefore: (map['remindDayBefore'] as bool?) ?? true,
      remindHourBefore: (map['remindHourBefore'] as bool?) ?? true,
    );
  }

  String get safeRelationship {
    final value = relationship.trim();
    if (value.isEmpty) {
      return 'Dost';
    }
    switch (value.toLowerCase()) {
      case 'friend':
        return 'Dost';
      case 'family':
        return 'Maşgala';
      case 'colleague':
        return 'Işdeş';
      case 'other':
        return 'Başga';
      default:
        return value;
    }
  }
}
