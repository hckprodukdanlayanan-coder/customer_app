import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment('SUPABASE_ANON_KEY');
}

Future<void> initializeSupabase() async {
  if (SupabaseConfig.url.isEmpty || SupabaseConfig.publishableKey.isEmpty) {
    throw StateError('Set SUPABASE_URL and SUPABASE_ANON_KEY with --dart-define.');
  }
  await Supabase.initialize(url: SupabaseConfig.url, publishableKey: SupabaseConfig.publishableKey);
}

SupabaseClient get supabase => Supabase.instance.client;
