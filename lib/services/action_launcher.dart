import 'package:url_launcher/url_launcher.dart';

Future<void> launchCall(String phone) async {
  final uri = Uri(scheme: 'tel', path: phone);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

Future<void> launchSms(String phone, String message) async {
  final uri = Uri(
    scheme: 'sms',
    path: phone,
    queryParameters: <String, String>{'body': message},
  );
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
