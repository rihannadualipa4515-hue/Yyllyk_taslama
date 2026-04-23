import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;

/// Provides an optional "trusted" clock by estimating an offset from network
/// time (HTTP Date header). Falls back to device time if unavailable.
///
/// Why: if the user sets an incorrect phone date, computing "next birthday"
/// from device time may be wrong by weeks/months. With a trusted offset we can:
/// - compute the correct remaining duration to the next birthday
/// - schedule local notifications relative to *device now* using that duration
///   (works even when the device's calendar date is wrong, as long as the clock
///   ticks normally).
class TrustedTimeService {
  TrustedTimeService._();

  static const String _boxName = 'settings';
  static const String _offsetMsKey = 'trustedTimeOffsetMs';
  static const String _lastSyncMsKey = 'trustedTimeLastSyncMs';

  static const Duration _defaultSyncTimeout = Duration(seconds: 3);
  static const Duration _defaultMaxAge = Duration(hours: 6);
  static const Duration _tickerInterval = Duration(seconds: 30);

  static int _offsetMs = 0;
  static int _lastSyncMs = 0;
  static Timer? _ticker;
  static bool _initialized = false;

  /// Emits the best-available current time. Updated periodically.
  static final ValueNotifier<DateTime> nowNotifier =
      ValueNotifier<DateTime>(DateTime.now());

  static Future<void> init() async {
    if (_initialized && Hive.isBoxOpen(_boxName)) return;
    await Hive.openBox(_boxName);
    _initialized = true;

    final box = Hive.box(_boxName);
    final storedOffset = box.get(_offsetMsKey);
    if (storedOffset is int) {
      _offsetMs = storedOffset;
    }
    final storedLast = box.get(_lastSyncMsKey);
    if (storedLast is int) {
      _lastSyncMs = storedLast;
    }

    _startTicker();
  }

  static void _startTicker() {
    _ticker ??= Timer.periodic(_tickerInterval, (_) {
      nowNotifier.value = now();
    });
    nowNotifier.value = now();
  }

  static DateTime now() => DateTime.now().add(Duration(milliseconds: _offsetMs));

  static Duration get offset => Duration(milliseconds: _offsetMs);

  static bool get hasTrustedOffset => _offsetMs != 0;

  static Future<void> syncIfNeeded({
    Duration maxAge = _defaultMaxAge,
    Duration timeout = _defaultSyncTimeout,
  }) async {
    final ageMs = DateTime.now().millisecondsSinceEpoch - _lastSyncMs;
    if (ageMs >= 0 && ageMs < maxAge.inMilliseconds) return;
    await sync(timeout: timeout);
  }

  /// Attempts to sync time offset using network time from HTTP Date headers.
  ///
  /// This does not change the device clock; it only stores an offset.
  static Future<void> sync({Duration timeout = _defaultSyncTimeout}) async {
    if (kIsWeb) return;

    // Avoid wasting time when there's definitely no connectivity.
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.isEmpty) return;
      if (results.length == 1 && results.first == ConnectivityResult.none) {
        return;
      }
    } catch (_) {
      // If connectivity check fails, still attempt sync.
    }

    final candidates = <Uri>[
      Uri.parse('https://www.google.com/generate_204'),
      Uri.parse('https://www.cloudflare.com/'),
      Uri.parse('https://example.com/'),
    ];

    final client = http.Client();
    DateTime? serverUtc;

    try {
      for (final uri in candidates) {
        try {
          final response = await client.head(uri).timeout(timeout);
          final dateHeader = response.headers['date'];
          if (dateHeader == null || dateHeader.trim().isEmpty) continue;
          serverUtc = HttpDate.parse(dateHeader).toUtc();
          break;
        } catch (_) {
          // Try next endpoint.
        }
      }
    } finally {
      client.close();
    }

    if (serverUtc == null) return;

    final deviceUtc = DateTime.now().toUtc();
    final newOffset = serverUtc.difference(deviceUtc).inMilliseconds;

    // Sanity clamp: ignore offsets > 365 days, likely bogus parsing/proxy.
    if (newOffset.abs() > const Duration(days: 365).inMilliseconds) {
      debugPrint('TrustedTime sync ignored: unreasonable offset=$newOffset ms');
      return;
    }

    _offsetMs = newOffset;
    _lastSyncMs = DateTime.now().millisecondsSinceEpoch;

    if (Hive.isBoxOpen(_boxName)) {
      final box = Hive.box(_boxName);
      await box.put(_offsetMsKey, _offsetMs);
      await box.put(_lastSyncMsKey, _lastSyncMs);
    }

    nowNotifier.value = now();
    debugPrint(
      'TrustedTime synced: offset=${Duration(milliseconds: _offsetMs)}',
    );
  }
}
