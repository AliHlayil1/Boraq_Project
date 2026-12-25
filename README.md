# Boraq | بُراق

Company administration dashboard for the Boraq intercity bus platform (Flutter Web, Arabic RTL).

## Run

```
flutter run -d chrome
flutter test
```

## Structure

```
lib/
  app/                 composition root, demo session
  core/                theme tokens, formatting, navigation, shared widgets
  features/<feature>/
    domain/            entities, repository contracts, use cases (no Flutter)
    data/              repository implementations
    presentation/      controller, screen, widgets
```

The dashboard and trips screens are built. Their data comes from `DemoDashboardRepository` and `DemoTripsRepository`, which keeps new and edited trips in memory only; Supabase implementations of `DashboardRepository` and `TripsRepository` replace them in `lib/app/boraq_app.dart`.

Design notes are in `docs/superpowers/specs`.
