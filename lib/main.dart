import 'package:flutter/material.dart';
import 'core/config/supabase_client.dart';
import 'core/theme/app_theme.dart';
import 'auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Object? startupError;
  try {
    await initializeSupabase();
  } catch (error, stackTrace) {
    startupError = error;
    debugPrint('Customer app startup failed: $error\n$stackTrace');
  }
  runApp(HarlesCustomerApp(startupError: startupError));
}

class HarlesCustomerApp extends StatelessWidget {
  const HarlesCustomerApp({super.key, this.startupError});

  final Object? startupError;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Harles Jujug',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: startupError == null
            ? const CustomerAuthGate()
            : _StartupErrorScreen(error: startupError!),
      );
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 40),
                const SizedBox(height: 12),
                const Text(
                  'Aplikasi customer gagal dimulai.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(error.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                const Text(
                  'Pastikan SUPABASE_URL dan SUPABASE_ANON_KEY disertakan '
                  'saat menjalankan aplikasi (contoh: '
                  '--dart-define-from-file=supabase.local.json).',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
}
