import 'dart:io';

import 'package:call_log/call_log.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Aggregate call history stats (Android only).
///
/// Returns null on unsupported platforms or if permission is denied.
Future<Map<String, dynamic>?> getAllTimeCallStats() async {
  if (kIsWeb) return {'error': 'web_not_supported'};
  if (!Platform.isAndroid) return {'error': 'android_only'};

  final permission = await Permission.phone.request();
  if (!permission.isGranted) return null;

  Iterable<CallLogEntry> entries;
  try {
    entries = await CallLog.get();
  } catch (e) {
    // Surface errors to the caller so UI can show a message instead of silently failing.
    return {'error': e.toString()};
  }

  final Map<String, int> contactTalkTime = {};
  final Map<String, int> missedCallsCount = {};
  final List<Map<String, dynamic>> incomingList = [];
  final List<Map<String, dynamic>> outgoingList = [];
  final List<Map<String, dynamic>> missedList = [];
  int totalTalkSeconds = 0;
  int totalIncoming = 0;
  int totalOutgoing = 0;
  int totalMissed = 0;

  for (final entry in entries) {
    final String key = (entry.name?.isNotEmpty ?? false)
        ? entry.name!
        : (entry.number ?? 'Unknown');

    final duration = entry.duration ?? 0;
    final mapped = {
      'name': entry.name ?? '',
      'number': entry.number ?? '',
      'timestamp': entry.timestamp ?? 0,
      'durationSeconds': duration,
    };

    if (duration > 0 &&
        (entry.callType == CallType.incoming ||
            entry.callType == CallType.outgoing)) {
      contactTalkTime[key] = (contactTalkTime[key] ?? 0) + duration;
      totalTalkSeconds += duration;

      if (entry.callType == CallType.incoming) {
        totalIncoming++;
        incomingList.add(mapped);
      }
      if (entry.callType == CallType.outgoing) {
        totalOutgoing++;
        outgoingList.add(mapped);
      }
    } else if (entry.callType == CallType.missed) {
      missedCallsCount[key] = (missedCallsCount[key] ?? 0) + 1;
      totalMissed++;
      missedList.add(mapped);
    }
  }

  double toMinutes(int seconds) => seconds / 60;
  double toHours(int seconds) => seconds / 3600;

  return {
    'totalTalkSeconds': totalTalkSeconds,
    'totalTalkMinutes': toMinutes(totalTalkSeconds),
    'totalTalkHours': toHours(totalTalkSeconds),
    'contactsTalkTime': contactTalkTime,
    'missedCalls': missedCallsCount,
    'totalCalls': entries.length,
    'totalIncoming': totalIncoming,
    'totalOutgoing': totalOutgoing,
    'totalMissed': totalMissed,
    'totalEntries': entries.length,
    'incomingList': incomingList,
    'outgoingList': outgoingList,
    'missedList': missedList,
  };
}
