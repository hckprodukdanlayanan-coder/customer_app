# Harles Jujug Customer

## Supabase configuration

The app has the public Supabase project URL and anon/publishable key configured
as defaults, so `flutter run` and VS Code launch work without extra flags.

You can override the defaults for another environment with
`--dart-define-from-file=supabase.local.json`. That file is git-ignored.

Run on a connected device or emulator:

```powershell
flutter run
```

Build an Android App Bundle:

```powershell
flutter build appbundle --release
```

The anon/publishable key is intended for client apps, but it does not replace
database security. Never put a `service_role` key in this app; enable and verify
Row Level Security policies for every exposed table before release.

## Android release signing

Before publishing to Google Play, configure a private upload keystore and use it
for the Android `release` signing configuration. Do not publish an artifact
signed with the debug key.
