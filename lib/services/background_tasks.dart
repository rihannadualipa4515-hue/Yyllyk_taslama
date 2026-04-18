import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';
import 'package:flutter/foundation.dart';

import 'call_log_archive_service.dart';

// Workmanager task name
const String kCallLogSyncTask = 'call_log_sync_task';

/// Registers periodic background sync for call logs (Android only).
Future<void> scheduleCallLogSync() async {
  if (kIsWeb || !Platform.isAndroid) return;

  await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);

  // Keep existing task if already registered.
  await Workmanager().registerPeriodicTask(
    kCallLogSyncTask,
    kCallLogSyncTask,
    frequency: const Duration(hours: 24),
    initialDelay: const Duration(minutes: 10),
    existingWorkPolicy: ExistingWorkPolicy.keep,
    constraints: Constraints(
      networkType: NetworkType.not_required,
      requiresBatteryNotLow: true,
    ),
  );
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    await CallLogArchiveService.syncWithSystemLog();
    return Future.value(true);
  });
}
