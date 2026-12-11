# Harles Jujug Customer

## Supabase configuration

The app reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` at build time. Flutter does
not load `supabase.local.json` automatically, so pass it to every run or build
command.

Create `supabase.local.json` from `supabase.local.example.json` and fill in the
Supabase project URL and anon/publishable key. This local file is git-ignored.

Run on a connected device or emulator:

```powershell
flutter run --dart-define-from-file=supabase.local.json
```

Build an Android App Bundle:

```powershell
flutter build appbundle --release --dart-define-from-file=supabase.local.json
```

The VS Code launch configurations also pass this file automatically.

The anon/publishable key is intended for client apps, but it does not replace
database security. Never put a `service_role` key in this app; enable and verify
Row Level Security policies for every exposed table before release.

## Android release signing

Before publishing to Google Play, configure a private upload keystore and use it
for the Android `release` signing configuration. Do not publish an artifact
signed with the debug key.
