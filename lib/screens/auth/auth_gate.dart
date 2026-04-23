import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../add_person_page.dart';
import 'auth_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: AuthService.currentUserNotifier,
      builder: (context, user, _) {
        if (user == null) return const AuthPage();
        return const AddPersonPage();
      },
    );
  }
}

