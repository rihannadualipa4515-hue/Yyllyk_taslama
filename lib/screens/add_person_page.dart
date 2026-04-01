import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/person.dart';
import '../services/notification_service.dart';
import '../services/person_store.dart';
import 'people_list_page.dart';

class AddPersonPage extends StatefulWidget {
  const AddPersonPage({super.key});

  @override
  State<AddPersonPage> createState() => _AddPersonPageState();
}

class _AddPersonPageState extends State<AddPersonPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  DateTime? _birthday;
  String _relationship = 'Dost';
  bool _actionCall = true;
  bool _actionMessage = true;
  bool _remindDayBefore = true;
  bool _remindHourBefore = true;

  final _relationships = const ['Dost', 'Maşgala', 'Işdeş', 'Başga'];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final initial = _birthday ?? DateTime(now.year - 20, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      setState(() {
        _birthday = picked;
      });
    }
  }

  Future<void> _savePerson() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_birthday == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doglan gününi saýlaň.')),
      );
      return;
    }

    final person = Person(
      id: DateTime.now().millisecondsSinceEpoch,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      birthday: _birthday!,
      relationship: _relationship,
      actionCall: _actionCall,
      actionMessage: _actionMessage,
      remindDayBefore: _remindDayBefore,
      remindHourBefore: _remindHourBefore,
    );

    try {
      await PersonStore.ensureOpen();
      await PersonStore.upsert(person);
    } catch (error, stackTrace) {
      debugPrint('Save person failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Adamy ýazga almak başartmady. Täzeden synanyşyň.'),
        ),
      );
      return;
    }

    var reminderScheduled = true;
    try {
      await NotificationService.instance.scheduleForPerson(person);
    } catch (error, stackTrace) {
      reminderScheduled = false;
      debugPrint('Schedule reminder failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          reminderScheduled
              ? 'Adam ýazga alyndy we ýatlatmalar goýuldy.'
              : 'Adam ýazga alyndy, ýöne ýatlatmalar başartmady. Debug logy barlaň.',
        ),
      ),
    );

    setState(() {
      _nameController.clear();
      _phoneController.clear();
      _birthday = null;
      _relationship = 'Dost';
      _actionCall = true;
      _actionMessage = true;
      _remindDayBefore = true;
      _remindHourBefore = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final birthdayText = _birthday == null
        ? 'Doglan gününi saýla'
        : DateFormat.yMMMMd().format(_birthday!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doglan güni ýazga al'),
        actions: [
          IconButton(
            tooltip: 'Adamlar sanawy',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PeopleListPage()),
              );
            },
            icon: const Icon(Icons.list_alt),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Ady',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ady hökmany.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Telefon belgisi',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Telefon belgisi hökmany.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickBirthday,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Doglan güni',
                      border: OutlineInputBorder(),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(birthdayText),
                        const Icon(Icons.calendar_month),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _relationship,
                  decoration: const InputDecoration(
                    labelText: 'Gatnaşyk',
                    border: OutlineInputBorder(),
                  ),
                  items: _relationships
                      .map(
                        (rel) => DropdownMenuItem(
                          value: rel,
                          child: Text(rel),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _relationship = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Doglan gününde ýerine ýetirilmeli işler',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                CheckboxListTile(
                  value: _actionCall,
                  title: const Text('Bu adama jaň et'),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _actionCall = value;
                    });
                  },
                ),
                CheckboxListTile(
                  value: _actionMessage,
                  title: const Text('Habar iber'),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _actionMessage = value;
                    });
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ýatlatmalar',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                CheckboxListTile(
                  value: _remindDayBefore,
                  title: const Text('1 gün öň'),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _remindDayBefore = value;
                    });
                  },
                ),
                CheckboxListTile(
                  value: _remindHourBefore,
                  title: const Text('1 sagat öň'),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _remindHourBefore = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _savePerson,
                  child: const Text('Adamy ýazga al'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
