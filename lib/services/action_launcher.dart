import 'dart:io';

import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> launchCall(String phone) async {
  final uri = Uri(scheme: 'tel', path: phone);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

Future<void> launchSms(String phone, String message) async {
  if (!await _ensureSmsPermission()) {
    return;
  }

  final uri = Uri(
    scheme: 'sms',
    path: phone,
    queryParameters: <String, String>{'body': message},
  );
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

Future<bool> _ensureSmsPermission() async {
  if (!Platform.isAndroid) {
    // iOS opens Messages without a dedicated SMS runtime permission.
    return true;
  }

  final status = await Permission.sms.status;
  if (status.isGranted) return true;

  final result = await Permission.sms.request();
  return result.isGranted;
}
