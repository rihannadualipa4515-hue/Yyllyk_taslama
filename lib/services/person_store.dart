import 'package:hive/hive.dart';
import '../models/person.dart';

class PersonStore {
  static const String boxName = 'people';
  static bool _initialized = false;

  static Future<void> init() async {
    await ensureOpen();
  }

  static Future<void> ensureOpen() async {
    if (_initialized && Hive.isBoxOpen(boxName)) {
      return;
    }
    await Hive.openBox(boxName);
    _initialized = true;
  }

  static Box<dynamic> get _box => Hive.box(boxName);

  static List<Person> getAll() {
    final people = <Person>[];
    for (final value in _box.values) {
      if (value is Map) {
        try {
          people.add(Person.fromMap(value));
        } catch (_) {}
      }
    }
    people.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return people;
  }

  static Person? getById(int id) {
    final value = _getByKey(id);
    if (value is Map) {
      return Person.fromMap(value);
    }
    return null;
  }

  static Future<void> upsert(Person person) async {
    await _box.put(person.id.toString(), person.toMap());
  }

  static Future<void> delete(int id) async {
    await _box.delete(id.toString());
    // Backward-compat: clean up any legacy int key if present.
    await _box.delete(id);
  }

  static dynamic _getByKey(int id) {
    final byString = _box.get(id.toString());
    if (byString != null) return byString;
    // Backward-compat: older entries may have int keys.
    return _box.get(id);
  }
}
