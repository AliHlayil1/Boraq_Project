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
  app/                 routes, admin shell page, Supabase project settings
  core/                theme tokens, formatting, navigation, form fields, shared widgets
  features/<feature>/
    domain/            entities, repository contracts, use cases (no Flutter)
    data/              repository implementations and their providers
    presentation/      providers, screen, forms, widgets
```

- **State:** Riverpod. Screens watch the providers in `<feature>_providers.dart`; the demo app and the tests override the repository providers.
- **Routes:** go_router, in `lib/app/boraq_router.dart`. Each screen has an address (`/#/trips`), and without a session only `/sign-in` opens. To add a screen, add its route there and list it in `builtDestinationsProvider`.
- **Forms:** reactive_forms, with the fields in `lib/core/forms`. Its own ready-made widgets use Flutter's bundled Material library and ignore this app's theme, so they are not used.

Sign-in, trips and buses use the Supabase project in `lib/app/supabase_config.dart`. The dashboard has sample figures only, so it opens in the demo app and not in the live one until Stage 8.

`docs/database.md` covers the database: deploying, creating the first company, access rules and open points.

Design notes are in `docs/superpowers/specs`.
