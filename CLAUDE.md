# Boraq | بُراق

Multi-company platform for intercity bus travel in Syria. This repository holds the **company admin dashboard**: Flutter Web, Arabic, right to left, on Supabase cloud.

Last updated: 2026-12-26, after Stage 4. **Next: Stage 5, bookings and payments.** Update "Status" and "Next steps" at the end of every stage.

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
- The current scope is the company admin screens only. The customer app, assistant app and Super Admin screens come later.
- The whole app uses go_router, Riverpod and reactive_forms.

## How to work

- One stage at a time: read its SRS sections, build only its scope, verify, report **PASS / PARTIAL / BLOCKED**, then go on to the next one.
- Do not invent business rules, roles or statistics. If the backend for something is missing, report it instead of pretending.
- No sample data in the live app. Never claim that cloud access rules work unless that was tested.
- Never edit a pushed migration (the first four are pushed); add a new file. Do not deploy, or create users or data in the cloud project.
- Never put the `service_role` or secret key in the app or the repository.
- `supabase/setup/first_company.sql` holds the user's real details: do not commit, overwrite or quote it. Stage with `git add -A -- . ':!supabase/setup/first_company.sql'`.

## Commands

```
flutter run -d chrome                           # live, needs an account
flutter run -d chrome -t lib/main_demo.dart     # sample data, no account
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
| 5 | Bookings and payments | **Next** |
| 6 | Passengers and seats inside bookings | Planned |
| 7 | Employees and assistants | Planned |
| 8 | Dashboard and reports on real figures | Planned; the dashboard is demo-only until then |
| 9 | In-app notifications, settings | Planned |
| 10 | Final audit | Planned |

At the last run, 129 app tests and 57 database tests passed.

Git: each stage has its own local branch, stacked on the one before: `stage-1a-database`, `stage-2-trips`, `stage-1b-sign-in`, `stage-3-buses`, `go-router-riverpod-reactive-forms`, `stage-4-drivers` (newest). Nothing is merged into `main`.

## Next steps

**Before Stage 5:** the user adds and edits a bus and a driver in the live app, which settles Stages 3 and 4.

**Stage 5, bookings and payments** (SRS 8, 9, 10.1; `boraq_4`, `boraq_9`)
- List, details, office booking with a basic seat picker, confirm, reject with a reason and full refund, cancellation requests, payment records, QR code.
- Database functions exist, including `create_booking`, `confirm_booking`, `reject_booking`, `resolve_booking_cancellation` and `pay_booking`. Payment is a mock.

**Stage 6, passengers** (SRS 4.3, 8.1, 8.2; `boraq_6`): passengers within a booking, seat changes, boarding status; at most six per booking. No standalone passenger directory.

**Stage 7, employees and assistants** (SRS 2.2 to 2.4, 3.2; `boraq_8`): list, add, edit, activate. Creating accounts needs a server function, because it uses the secret key.

**Stage 8, dashboard and reports** (SRS 14; `boraq_2`, `boraq_11`): approve the metric definitions first. Proposed: revenue is paid minus refunded; occupancy is assigned seats divided by all seats on trips that are not cancelled. Remove the activity feed, and add the dashboard to `builtDestinationsProvider`.

**Stage 9, notifications and settings** (SRS 13; `boraq_12`, `boraq_13`): in-app only, including upcoming-trip reminders. The SRS has no settings page, so ask first.

**Expenses screen** (SRS 12; `boraq_10`): recording expenses works in the trip details; a separate screen has no stage yet.

**No stage yet, and no designs:** customer app, assistant app, Super Admin screens. The scope needs a decision.

### Questions for the user

- Is VIP seating 1+1? Assumed.

## Architecture

```
lib/
  app/        routes, admin shell page, Supabase settings
  core/       theme, forms, widgets, navigation, formatting, seating, session
  features/<feature>/
    domain/         entities, repository contracts, use cases (no Flutter)
    data/           Supabase and demo repositories, repository provider
    presentation/   <feature>_providers.dart, screen, forms, widgets
```

- **Widgets:** import `package:material_ui/material_ui.dart`, never `flutter/material`.
- **Riverpod:** an `AsyncNotifier` loads the data and holds its changes, a `Notifier` holds the filter, and a `Provider` gives the visible rows. A failed reload after a successful save must not be reported as a failed save. Automatic retry is off; screens use `BoraqAsyncView`.
- **go_router:** `lib/app/boraq_router.dart`. For a new screen, add its route there and list it in `builtDestinationsProvider` and in `lib/main_demo.dart`. Wrap its content in `BoraqPage`.
- **reactive_forms:** use the fields in `lib/core/forms`; the package's own widgets ignore this theme. Errors appear on submitting (`markAllAsTouched`). Saving goes through the `FormSubmission` mixin.
- **Time:** show and enter times in Syria time (`lib/core/time/syria_time.dart`).
- **Permissions:** `AdminSession` hides actions, but the database enforces the rules.
- **Tests:** build the app with `testApp(...)` from `test/support/test_app.dart`; test Supabase repositories against `FakeSupabase`.

## Rules already in place

- Trip statuses: scheduled, ongoing, completed, cancelled.
- A trip's bus and driver cannot change after it is created, nor its cities while it has active bookings.
- Rest stops are breaks only: no boarding or leaving.
- Each trip keeps a copy of its bus's layout. A layout change reaches only upcoming trips with no seats sold.
- A deactivated bus or driver keeps its scheduled trips but gets no new ones.
- Drivers are records, not accounts. Their `national_id` column is not shown, because SRS 5 does not mention it.
- Seat column 1 is on the left, facing forward.

## Design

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
