import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../services/action_launcher.dart';
import '../services/notification_service.dart';
import '../services/person_store.dart';
import '../utils/messages.dart';

class PeopleListPage extends StatelessWidget {
  const PeopleListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ýazga alnan adamlar'),
      ),
      body: FutureBuilder<void>(
        future: PersonStore.ensureOpen(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Text('Adamlar ýüklenmedi. Täzeden synanyşyň.'),
            );
          }

          return ValueListenableBuilder(
            valueListenable: Hive.box(PersonStore.boxName).listenable(),
            builder: (context, Box box, _) {
              final people = PersonStore.getAll();
              if (people.isEmpty) {
                return const Center(
                  child: Text('Heniz ýazga alnan adam ýok.'),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: people.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final person = people[index];
                  final birthday = DateFormat.yMMMMd().format(person.birthday);
                  return Dismissible(
                    key: ValueKey(person.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.red.shade400,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) async {
                      await NotificationService.instance.cancelForPerson(person);
                      await PersonStore.delete(person.id);
                    },
                    child: Card(
                      child: ListTile(
                        title: Text(person.name),
                        subtitle: Text('${person.safeRelationship} • $birthday'),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'Jaň et',
                              icon: const Icon(Icons.call),
                              onPressed: person.actionCall
                                  ? () => launchCall(person.phone)
                                  : null,
                            ),
                            IconButton(
                              tooltip: 'Habar iber',
                              icon: const Icon(Icons.message),
                              onPressed: person.actionMessage
                                  ? () => launchSms(
                                        person.phone,
                                        buildBirthdaySms(person),
                                      )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
