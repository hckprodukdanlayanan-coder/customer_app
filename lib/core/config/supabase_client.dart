import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://njojbkcosuskzdfgbsow.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5qb2pia2Nvc3Vza3pkZmdic293Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4Nzc4NDIsImV4cCI6MjExMjQ1Mzg0Mn0.-S1ygPPmPv5ubH1tt4hcyS9Xxun6p93SoCwHBiQXI9M',
  );
}

Future<void> initializeSupabase() async {
  if (SupabaseConfig.url.isEmpty || SupabaseConfig.publishableKey.isEmpty) {
    throw StateError(
        'Set SUPABASE_URL and SUPABASE_ANON_KEY with --dart-define.');
  }
  await Supabase.initialize(
      url: SupabaseConfig.url, publishableKey: SupabaseConfig.publishableKey);
}

SupabaseClient get supabase => Supabase.instance.client;
