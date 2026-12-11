import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_client.dart';
import '../../core/theme/app_theme.dart';

class CustomerLoginScreen extends StatefulWidget {
  const CustomerLoginScreen({super.key});

  @override
  State<CustomerLoginScreen> createState() => _CustomerLoginScreenState();
}

class _CustomerLoginScreenState extends State<CustomerLoginScreen> {
  bool loading = false;
  String? error;

  Future<void> _signInWithGoogle() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final redirectTo = kIsWeb
          ? Uri.base.origin
          : 'io.supabase.harlesjujug.customer://login-callback';
      await supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectTo,
      );
    } catch (e) {
      if (mounted) setState(() => error = 'Login Google gagal: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.motorcycle, color: AppColors.teal, size: 56),
                      const SizedBox(height: 16),
                      const Text('Harles Jujug', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      const Text('Masuk sebagai pelanggan untuk memesan layanan.'),
                      const SizedBox(height: 24),
                      if (error != null) ...[
                        Text(error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: loading ? null : _signInWithGoogle,
                          icon: const Icon(Icons.login),
                          label: Text(loading ? 'Membuka Google...' : 'Lanjutkan dengan Google'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Customer tidak menggunakan login email/password.', style: TextStyle(fontSize: 12, color: Colors.black54), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
