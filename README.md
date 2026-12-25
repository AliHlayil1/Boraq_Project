# Boraq | بُراق

Company administration dashboard for the Boraq intercity bus platform (Flutter Web, Arabic RTL).

## Run

```
flutter run -d chrome                           # live, needs an account
flutter run -d chrome -t lib/main_demo.dart    # sample data, no account
flutter test
```

## Structure

```
lib/
  app/                 composition root, Supabase project settings
  core/                theme tokens, formatting, navigation, shared widgets
  features/<feature>/
    domain/            entities, repository contracts, use cases (no Flutter)
    data/              repository implementations
    presentation/      controller, screen, widgets
```

Sign-in and trips use the Supabase project in `lib/app/supabase_config.dart`. The dashboard has sample figures only, so it opens in the demo app and not in the live one until Stage 8.

`docs/database.md` covers the database: deploying, creating the first company, access rules and open points.

Design notes are in `docs/superpowers/specs`.
