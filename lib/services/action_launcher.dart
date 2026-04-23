import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> launchCall(String phone) async {
  final uri = Uri(scheme: 'tel', path: phone);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else {
    debugPrint('Cannot launch call URI: $uri');
  }
}

Future<void> launchSms(String phone, String message) async {
  // This only opens the user's Messages/SMS app via intent/scheme and does not
  // require SMS runtime permissions.
  final encoded = Uri.encodeComponent(message);
  final uri = Uri.parse(
    Platform.isIOS ? 'sms:$phone&body=$encoded' : 'sms:$phone?body=$encoded',
  );
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else {
    debugPrint('Cannot launch SMS URI: $uri');
  }
}
