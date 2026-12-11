import 'package:flutter/material.dart';
import 'core/config/supabase_client.dart';
import 'screens/auth/customer_login_screen.dart';
import 'screens/home/home_screen.dart';

class CustomerAuthGate extends StatelessWidget {
  const CustomerAuthGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: supabase.auth.onAuthStateChange,
        builder: (context, snapshot) {
          final session = supabase.auth.currentSession;
          return session == null ? const CustomerLoginScreen() : const HomeScreen();
        },
      );
}
