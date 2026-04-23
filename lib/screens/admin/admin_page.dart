import 'package:flutter/material.dart';

import '../../models/registered_user.dart';
import '../../services/settings_service.dart';
import '../../services/user_registry_service.dart';
import '../../services/user_sync_service.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  Future<List<RegisteredUser>>? _future;

  @override
  void initState() {
    super.initState();
    _future = UserRegistryService.readAll();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = UserRegistryService.readAll();
    });
  }

  Future<void> _syncNow() async {
    final result = await UserSyncService.syncAll();
    if (!mounted) return;
    final error = result['error'];
    final skipped = result['skipped'];
    final sent = result['sent'];
    final text = error != null
        ? 'Sync ýalňyşlygy: $error'
        : (skipped != null ? 'Sync geçildi: $skipped' : 'Ugradyldy: $sent');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin panel'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<List<RegisteredUser>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final users = snap.data ?? const [];
          if (users.isEmpty) {
            return const Center(child: Text('Hasaba alnan ulanyjy ýok'));
          }
          users.sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sync sazlamasy',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      ValueListenableBuilder<bool>(
                        valueListenable: SettingsService.adminSyncEnabledNotifier,
                        builder: (context, enabled, _) {
                          return SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Internet bolsa admin-a ugrat'),
                            value: enabled,
                            onChanged: SettingsService.setAdminSyncEnabled,
                          );
                        },
                      ),
                      ValueListenableBuilder<String>(
                        valueListenable: SettingsService.adminSyncUrlNotifier,
                        builder: (context, url, _) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Admin Sync URL'),
                            subtitle: Text(url.isEmpty ? '(boş)' : url),
                            trailing: FilledButton(
                              onPressed: _syncNow,
                              child: const Text('Sync now'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ...users.map((u) {
                final created =
                    DateTime.fromMillisecondsSinceEpoch(u.createdAtMs);
                final synced = UserSyncService.isSynced(u);
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        u.username.isNotEmpty ? u.username[0].toUpperCase() : '?',
                      ),
                    ),
                    title: Text(u.username),
                    subtitle: Text('${u.email}\nDöredilen: $created'),
                    isThreeLine: true,
                    trailing: Icon(
                      synced ? Icons.cloud_done : Icons.cloud_upload,
                      color: synced ? Colors.green : Colors.orange,
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

