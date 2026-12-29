# Boraq | بُراق

The Boraq intercity bus platform, Arabic and right to left: the company dashboard and the Super Admin app (Flutter Web), the assistant app and the customer app (Android).

## Run

```
flutter pub get        # once, in the repository root

cd apps/admin          # the dashboard
flutter run -d chrome                           # live, needs an account
flutter run -d chrome -t lib/main_demo.dart     # sample data, no account
flutter test
```

The other apps run the same way from their own folders; `CLAUDE.md` lists every command.

## Structure

```
apps/
  admin/               company dashboard
  super_admin/         Super Admin app
  assistant/           assistant app
  customer/            customer app
packages/
  boraq_shared/        theme, forms, widgets, session, and the features apps share
  boraq_test_support/  test helpers
supabase/              migrations, server functions, database tests
```

Each feature has the layers `domain` (entities, repository contracts, use cases, no Flutter), `data` (repositories and their providers) and `presentation` (providers, screen, forms, widgets).

- **State:** Riverpod. Screens watch the providers in `<feature>_providers.dart`; the demo app and the tests override the repository providers.
- **Routes:** go_router, in `apps/admin/lib/app/boraq_router.dart`. Each screen has an address (`/#/trips`), and without a session only `/sign-in` opens. Employees reach only the screens that `AdminDestination` does not mark as admin-only.
- **Forms:** reactive_forms, with the fields in `packages/boraq_shared/lib/core/forms`. Its own ready-made widgets use Flutter's bundled Material library and ignore this app's theme, so they are not used.

The live app uses the Supabase project in `packages/boraq_shared/lib/app/supabase_config.dart`. Creating staff accounts also needs the server function in `supabase/functions/create-staff`.

`docs/database.md` covers the database: deploying, creating the first company, access rules and open points.

Design notes are in `docs/superpowers/specs`.
