# Boraq | بُراق

Multi-company platform for intercity bus travel in Syria. This repository holds the **company admin dashboard** (Flutter Web) and the **assistant app** (Android), both Arabic, right to left, on Supabase cloud.

Last updated: 2026-12-26, after the assistant app. **The dashboard and the assistant app are built; next are the user's steps under "Next steps".** Update "Status" and "Next steps" at the end of every stage.

## Sources, in order of authority

1. The user's decisions below.
2. **SRS:** `C:\Users\AliHlyl\Desktop\Boraq System\System Analysis\SRS\Boraq_SRS_v1.md`. The only source of business rules.
3. `writing-block.md`: the staged process. Its seven-table limit, USD prices and ban on rest stops lose to the SRS.
4. **Mockups:** `C:\Users\AliHlyl\Desktop\Boraq System\design ui ux\boraq_N`. A visual reference only, never a source of features.

More detail: `docs/database.md` (schema, access, open points) and `docs/stage-0-audit.md` (SRS mapping, unsupported mockup elements; its section 1 is out of date). `docs/superpowers` holds the first dashboard's plan and spec, from before the current architecture.

## Decisions by the user

- SYP only, no USD.
- Stay as close as possible to the SRS; add something only where it is necessary.
- Supabase runs in the cloud. Claude writes migration files; **the user pushes them**.
- An unpaid booking holds its seats until an admin rejects it.
- Cancelling a trip refunds its paid bookings in full.
- Employees may read operations and create office bookings.
- Work continues through the stages without stopping for approval; stop only for a decision (2026-12-26).
- The current scope is the dashboard and the assistant app. The customer app and Super Admin screens come later.
- Assistant app (plan approved 2026-12-26): boarding is confirmed only after scanning the ticket; starting or ending a trip warns about passengers who have not boarded but does not block it; no time limit on starting; Android id `com.boraq.assistant`, which can never change once published.
- Staff should get notifications (2026-12-26). This goes beyond SRS 13.3, which lists customer events only. Left for last, at the user's request. Not built. Events, as Claude suggested and the user left to it: a new booking and a cancellation request go to the admin and employees, a payment to confirm goes to the admin.
- The current settings screen is enough for now (2026-12-26).
- VIP seating is 1+1 (2026-12-26).
- The whole app uses go_router, Riverpod and reactive_forms.

## How to work

- One stage at a time: read its SRS sections, build only its scope, verify, report **PASS / PARTIAL / BLOCKED**, then go on to the next one.
- Do not invent business rules, roles or statistics. If the backend for something is missing, report it instead of pretending.
- No sample data in the live app. Never claim that cloud access rules work unless that was tested.
- Never edit a pushed migration (the first four are pushed; 5, 6 and 7 are not yet); add a new file. Do not deploy, or create users or data in the cloud project.
- Never put the `service_role` or secret key in the app or the repository.
- `supabase/setup/first_company.sql` holds the user's real details: do not commit, overwrite or quote it. Stage with `git add -A -- . ':!supabase/setup/first_company.sql'`.

## Commands

```
flutter run -d chrome                           # live, needs an account
flutter run -d chrome -t lib/main_demo.dart     # sample data, no account
flutter run -t lib/main_assistant.dart          # assistant app on a phone, live
flutter run -t lib/main_assistant_demo.dart     # assistant app, sample data, no camera
flutter build apk -t lib/main_assistant.dart    # assistant app to install
dart format lib test
flutter analyze
flutter test
cd supabase/tests && npm install && npm test    # migrations on local PostgreSQL
```

## Status

| Stage | Work | State |
| --- | --- | --- |
| 0 | Audit and SRS mapping | Done |
| 1A | Database: tables, access rules, functions, tests | Done, pushed to the cloud |
| 1B | Supabase connection, sign-in, session and roles | Done |
| 2 | Trips: schedule, edit, cancel, rest stops, expenses | Done |
| 3 | Buses and the seat layout editor | Built; saving a bus in the cloud while signed in is not confirmed |
| – | Move to go_router, Riverpod and reactive_forms | Done |
| 4 | Drivers | Built; saving a driver in the cloud while signed in is not confirmed |
| 5 | Bookings and payments | Built; migration 5 is not pushed, and nothing was tried in the cloud |
| 6 | Passengers and seats inside bookings | Built: a passenger list per trip and day |
| 7 | Employees and assistants | Built; migration 6 is not pushed and the function `create-staff` is not deployed |
| – | Expenses screen: list, record, correct, delete | Built |
| 8 | Dashboard and reports on real figures | Built; the figures were not compared with the cloud |
| 9 | In-app notifications, settings | Built; nothing sends notifications to staff yet, though the user wants it |
| 10 | Final audit | Done locally: analysis, tests and the web build pass |
| – | Assistant app: sign-in, trips, passengers, scanning, boarding, start and end | Built; migration 7 is not pushed; never run on a phone or against the cloud, and the camera is untried |

At the last run, 236 app tests and 65 database tests passed.

Git: each stage has its own local branch, stacked on the one before: `stage-1a-database`, `stage-2-trips`, `stage-1b-sign-in`, `stage-3-buses`, `go-router-riverpod-reactive-forms`, `stage-4-drivers`, `stage-5-bookings-payments`, `stage-6-passengers`, `stage-7-employees`, `expenses-screen`, `stage-8-dashboard-reports`, `stage-9-notifications-settings`, `assistant-app` (newest). Nothing is merged into `main`, and the repository has no remote.

The user committed `first_company.sql` with real details in `b19a3e3`. Before the first push to any remote, warn the user and ask how to handle it, because the details stay in the history.

## Next steps

**The user, for the live app** (steps in `docs/database.md`):

1. Push migrations 5, 6 and 7: `npx supabase db push --dry-run`, then `npx supabase db push`.
2. Deploy the staff function: `npx supabase functions deploy create-staff`.
3. Sign in and try each screen once: save a bus, a driver, a trip, a booking, an expense and a staff account. Nothing signed in has been tried in the cloud yet.
4. Install the assistant app, sign in as an assistant, scan a ticket from a confirmed booking's details, board its passengers, then start and end the trip.

**Then, for Claude:** staff notifications, last of all, for the events under "Decisions by the user". They need a new migration that creates the notifications; the screen and the unread badges already exist.

### Open questions for the user

Ask these at the start of the next session:

1. What comes after that: the customer app or the Super Admin screens? None has a stage or designs yet.
2. Did pushing migrations 5 to 7, deploying `create-staff` and the signed-in tries work? Any errors?

## Architecture

```
lib/
  app/        routes, admin shell page, Supabase settings
  core/       theme, forms, widgets, navigation, formatting, seating, session
  features/<feature>/
    domain/         entities, repository contracts, use cases (no Flutter)
    data/           Supabase and demo repositories, repository provider
    presentation/   <feature>_providers.dart, screen, forms, widgets
  assistant/  the assistant app: domain, data, presentation (own router and shell)
```

- **Widgets:** import `package:material_ui/material_ui.dart`, never `flutter/material`.
- **Riverpod:** an `AsyncNotifier` loads the data and holds its changes, a `Notifier` holds the filter, and a `Provider` gives the visible rows. A failed reload after a successful save must not be reported as a failed save. Automatic retry is off; screens use `BoraqAsyncView`.
- **go_router:** `lib/app/boraq_router.dart`. For a new screen, add it to `AdminDestination` and its route there. Give `lib/main_demo.dart` and `test/support/test_app.dart` a demo repository for it. Wrap its content in `BoraqPage`.
- **reactive_forms:** use the fields in `lib/core/forms`; the package's own widgets ignore this theme. Errors appear on submitting (`markAllAsTouched`). Saving goes through the `FormSubmission` mixin.
- **Two apps:** `BoraqApp` holds what they share and takes the router and theme. `SupabaseAuthRepository(roles:)` decides who may sign in. The Android project is the assistant app; the assistant app uses `BoraqTheme.mobile`.
- **Time:** show and enter times in Syria time (`lib/core/time/syria_time.dart`).
- **Permissions:** `AdminSession` hides actions, but the database enforces the rules.
- **Tests:** build the app with `testApp(...)` from `test/support/test_app.dart`; the assistant app with `assistantApp(...)` from `test/support/assistant_app.dart`; test Supabase repositories against `FakeSupabase`.

## Rules already in place

- Trip statuses: scheduled, ongoing, completed, cancelled.
- A trip's bus and driver cannot change after it is created, nor its cities while it has active bookings.
- Rest stops are breaks only: no boarding or leaving.
- The trips screen shows every day by default, coming trips first; choosing a day is an optional filter. Its summary cards count today only.
- Each trip keeps a copy of its bus's layout. A layout change reaches only upcoming trips with no seats sold.
- A deactivated bus or driver keeps its scheduled trips but gets no new ones.
- Drivers are records, not accounts. Their `national_id` column is not shown, because SRS 5 does not mention it.
- Cancelling a trip cancels its bookings, frees their seats and refunds the paid ones (migration 5).
- Office staff change seats only in office bookings; customers change their own in their app.
- Employees see no dashboard, staff, expenses or reports; their first screen is trips (`AdminDestination.isAdminOnly`).
- The admin creates staff accounts with a first password through the server function `create-staff`; roles never change afterwards.
- Revenue is what was paid and not refunded; occupancy is held seats divided by all seats on trips that are not cancelled. The dashboard shows today (payments by the day they were paid, expenses by the day they were recorded); reports take trips by departure day.
- Assistants see a driver's name and phone only through the view `assigned_trip_drivers`, for their own trips (migration 7).
- The assistant's current trip is the one under way, else the next scheduled from today on.
- Left out of the assistant designs because the SRS does not have them: GPS, connection status, phone sign-in, forgotten password, garage names, stop times, alert settings.
- Upcoming-trip reminders (SRS 13.3) are for customers and wait for the customer app.
- Seat column 1 is on the left, facing forward.

## Design

The assistant app's mockups are in `C:\Users\AliHlyl\Desktop\Boraq System\design ui ux\ui ux assistant app`.

Tokens live in `lib/core/theme/boraq_theme.dart`. Use them; do not write colours or sizes by hand.

| Role | Colour |
| --- | --- |
| Primary (sidebar, main buttons) | `#173B63` |
| Secondary (selection, links) | `#2878C7` |
| Accent (logo, live status) | `#19A7A0` |
| Background / surface | `#F5F7FA` / `#FFFFFF` |
| Text / muted text | `#172B4D` / `#4C5E83` |
| Borders | `#DFE2EC` |
| Success / warning / error | `#006D30` / `#9B4500` / `#B91C1C` |

- **Type:** IBM Plex Sans Arabic, with IBM Plex Mono for references. Digits are Western and tabular.
- **Shape:** spacing 4, 8, 16, 24; radius 8 for controls, 12 for cards, full for badges.
- **Layout:** sidebar on the right, top bar with search, content up to 1392 wide. Check 1280 and 390 wide; nothing may overflow.
- **Screen pattern:** `BoraqPageHeader` with the main action, summary cards, then a table card with filters, and dialogs for details and forms. Every screen has loading, failure with retry, and empty states.
- **Text:** all interface text is Arabic. Wrap references and other left-to-right text in `BoraqFormat.ltr`.

| Mockup | Screen | Mockup | Screen |
| --- | --- | --- | --- |
| `boraq_1.md` | Design system | `boraq_8` | Employees |
| `boraq_2` | Dashboard | `boraq_9` | Payments |
| `boraq_3` | Trips | `boraq_10` | Expenses |
| `boraq_4` | Bookings | `boraq_11` | Reports |
| `boraq_5` | Buses | `boraq_12` | Notifications |
| `boraq_6` | Passengers | `boraq_13` | Settings |
| `boraq_7` | Drivers | | |
