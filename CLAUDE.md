# Boraq | بُراق

Multi-company platform for intercity bus travel in Syria. This repository holds the **company admin dashboard** (Flutter Web), the **Super Admin app** (Flutter Web), the **assistant app** and the **customer app** (both Android), all Arabic, right to left, on Supabase cloud.

Last updated: 2026-12-29, after the staff notifications. **All four apps are built; next are the user's steps under "Next steps".** Update "Status" and "Next steps" at the end of every stage.

The repository is a monorepo: one folder per app in `apps/`, and what they share in `packages/`. `docs/monorepo-migration.md` tells how it was moved and checked.

## Sources, in order of authority

1. The user's decisions below.
2. **SRS:** `C:\Users\AliHlyl\Desktop\Boraq System\System Analysis\SRS\Boraq_SRS_v1.md`. The only source of business rules.
3. `writing-block.md`: the staged process, brought in line with the SRS and the decisions below on 2026-12-26.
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
- The current scope is the dashboard, the assistant app, the Super Admin app and the customer app.
- Assistant app (plan approved 2026-12-26): boarding is confirmed only after scanning the ticket; starting or ending a trip warns about passengers who have not boarded but does not block it; no time limit on starting; Android id `com.boraq.assistant`, which can never change once published.
- Staff should get notifications (2026-12-26). This goes beyond SRS 13.3, which lists customer events only. Built on 2026-12-29. Events, as Claude suggested and the user left to it: a new booking and a cancellation request go to the admin and employees, a payment to confirm goes to the admin.
- The current settings screen is enough for now (2026-12-26).
- VIP seating is 1+1 (2026-12-26).
- Super Admin web app (plan approved 2026-12-27): a separate app; the Super Admin sees companies, their admins and counts per company, never the names of employees, drivers or passengers, and no money.
- Deactivating a company (2026-12-27): new bookings stop at once and existing ones stay. It is fully deactivated, which locks out its staff, only once it has no ongoing trip and no scheduled trip with active bookings; the Super Admin then presses it again.
- The System Overview design is merged into the Super Admin dashboard, and System Settings is left out (2026-12-27).
- Customer app (plan approved 2026-12-27): where the design and the SRS differ, the SRS wins, and the app tells the customer in the right place that the feature is not available.
- Customer payment uses the ShamCash design, clearly marked as a trial, and never asks for a wallet number (2026-12-27).
- Customers confirm their email and reset a forgotten password with a 6-digit code by email; the user sets up SMTP (2026-12-27).
- Trip reminders go out both 24 and 3 hours before departure (2026-12-27).
- The customer app's Android id is `com.boraq.customer`, which can never change once published (2026-12-27).
- Use Opus 5.6 for complex tasks and Sonnet 5.6 for simple, ordinary ones (2026-12-27).
- The whole app uses go_router, Riverpod and reactive_forms.

## How to work

- One stage at a time: read its SRS sections, build only its scope, verify, report **PASS / PARTIAL / BLOCKED**, then go on to the next one.
- Do not invent business rules, roles or statistics. If the backend for something is missing, report it instead of pretending.
- No sample data in the live app. Never claim that cloud access rules work unless that was tested.
- Never edit a pushed migration (1 to 9 are pushed, 10 is not); add a new file. Do not deploy, or create users or data in the cloud project.
- Never put the `service_role` or secret key in the app or the repository.
- `supabase/setup/first_company.sql` holds the user's real details: do not commit, overwrite or quote it. Stage with `git add -A -- . ':!supabase/setup/first_company.sql'`.

## Commands

```
flutter pub get                                  # once, in the repository root, for every package

# in apps/admin
flutter run -d chrome                            # live, needs an account
flutter run -d chrome -t lib/main_demo.dart      # sample data, no account

# in apps/super_admin
flutter run -d chrome                                    # live
flutter run -d chrome -t lib/main_super_admin_demo.dart  # sample data

# in apps/assistant
flutter run --flavor assistant                                   # on a phone, live
flutter run --flavor assistant -t lib/main_assistant_demo.dart   # sample data, no camera
flutter build apk --flavor assistant                             # to install

# in apps/customer
flutter run --flavor customer                                    # on a phone, live
flutter run --flavor customer -t lib/main_customer_demo.dart     # sample data; the email code is 123456
flutter build apk --flavor customer                              # to install

# in the repository root
dart format apps packages
flutter analyze                                  # every package
bash tools/monorepo/check.sh                     # analysis, database tests and every package's tests

flutter test                                     # in one app or package
cd supabase/tests && npm install && npm test     # migrations on local PostgreSQL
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
| 5 | Bookings and payments | Built; migration 5 is pushed, but nothing was tried in the cloud |
| 6 | Passengers and seats inside bookings | Built: a passenger list per trip and day |
| 7 | Employees and assistants | Built; migration 6 is pushed, the function `create-staff` is not known to be deployed |
| – | Expenses screen: list, record, correct, delete | Built |
| 8 | Dashboard and reports on real figures | Built; the figures were not compared with the cloud |
| 9 | In-app notifications, settings | Built; staff are notified since migration 10, which is not pushed; live updates were not tried in the cloud |
| 10 | Final audit | Done locally: analysis, tests and the web build pass |
| – | Assistant app: sign-in, trips, passengers, scanning, boarding, start and end | Built; the release APK is installed on the user's Redmi phone (Android 15). Migration 7 is pushed; signing in, the cloud and the camera are not confirmed |
| 12 | Super Admin app: sign-in, dashboard, companies, company details, admins, profile | Built and tested locally; migration 8 is pushed; `create-company-admin` is not known to be deployed, and nothing else was confirmed in the cloud |
| 13 | Customer app: browsing, account, booking, trial payment, bookings, tickets, notifications | Built and tested locally; migration 9 is pushed; the email code does not arrive yet (2026-12-27), and nothing else was confirmed in the cloud or on a phone |

At the last run (2026-12-29), 314 app tests and 95 database tests passed: 192 admin, 53 customer, 21 assistant, 21 super_admin and 27 boraq_shared.

Git: each stage has its own local branch, stacked on the one before: `stage-1a-database`, `stage-2-trips`, `stage-1b-sign-in`, `stage-3-buses`, `go-router-riverpod-reactive-forms`, `stage-4-drivers`, `stage-5-bookings-payments`, `stage-6-passengers`, `stage-7-employees`, `expenses-screen`, `stage-8-dashboard-reports`, `stage-9-notifications-settings`, `assistant-app`, `super-admin`, `customer-app`. All of that is merged into `main`, which is on GitHub (`origin`). The monorepo (`monorepo-migration`) and the staff notifications (`staff-notifications`) were merged into the local `main` on 2026-12-31, which is not pushed yet; `monorepo-stage-5-wip` is superseded and was not merged; the tag `pre-monorepo` marks the project before it.

The user committed `first_company.sql` with real details in `b19a3e3`. The file is on GitHub, in `origin/main` and its history. The user was told on 2026-12-29 and has not decided yet: ask how to handle it before the next push.

## Work log

Everything done so far, in order, with its commit. All of it is dated 2026-12-26 in git.

1. **First screens** (`bd53384`): dashboard and trips on sample data, from the mockups.
2. **Audit** (stage 0): compared the SRS, the first schema document, the mockups and the code in `docs/stage-0-audit.md`. The user decided that the SRS wins where they differ.
3. **Database** (`5f29e1b`): migrations 1 to 4 with tables, access rules, functions and server access, and tests on local PostgreSQL.
4. **Trips on the SRS** (`0911f8f`): rest stops, details, expenses, cancelling, and the cloud push prepared.
5. **Sign-in** (`58e5610`): Supabase connection, session and roles; trips connected to the cloud.
6. **Buses** (`e6c8f30`): bus records and the seat layout editor.
7. **Architecture** (`59c1447`, `5e7cb6d`): moved to go_router, Riverpod and reactive_forms; wrote this file.
8. **Drivers** (`47ded08`).
9. **Bookings and payments** (`ac42e4b`): migration 5 refunds the paid bookings of a cancelled trip.
10. **Passengers** (`97c960d`): a list per trip and day.
11. **Employees and assistants** (`bca5219`): migration 6 and the server function `create-staff`.
12. **Expenses** (`63e3f6b`), then **dashboard and reports on real figures** (`e40b3d1`).
13. **Notifications, settings and the final audit** (`0cd4983`): the dashboard's screens were complete.
14. **Decisions recorded** (`2fff95e`), after the user filled in `first_company.sql` (`b19a3e3`).
15. **Trips screen fix** (`74da78c`): it loaded only today or one chosen day, so other trips were missing. It now loads every day, without the 1,000-row cut-off; the day is an optional filter, each row shows its date, and adding a trip clears the filters.
16. **Assistant app** (`191877c`), from the plan the user approved:
    - Moved the sign-in form, password form and app wrapper out of the dashboard so both apps share them.
    - Set up Android: name, id, icon, internet and camera permissions; added `mobile_scanner` and `url_launcher`.
    - Wrote migration 7 and its test.
    - Built sign-in, home, trip, passengers, scanning, boarding, start and end, profile and password, plus a demo version.
    - Fixed the APK build: Kotlin's incremental cache fails when the project and the pub cache are on different drives, so `android/gradle.properties` turns it off.
    - Fixed a message bar that could cover the confirm button when ending a trip; a test found it.
    - Checked the screens in rendered screenshots and built the release APK, signed with the test key.
17. **Installed the APK** on the user's Redmi phone at their request. It was not opened by Claude.
18. **Documents:** this log, and `writing-block.md` brought up to date.
19. **Super Admin app** (2026-12-27, on branch `super-admin`), from the plan the user approved:
    - Migration 8: `companies.accepts_bookings`, `deactivate_company`, `activate_company` and `platform_overview`; `create_booking` refuses with `bookings_stopped`. A company's status can no longer be changed by a direct update.
    - Server function `create-company-admin`: an admin for an existing company, or a new company together with its first admin, all or nothing.
    - The sidebar, search field, profile card and summary card are now shared with the dashboard.
    - Office staff of a stopped company see why a new booking is refused.
20. **Customer app** (2026-12-27, on branch `customer-app`), from the plan the user approved:
    - Migration 9: the plate number in `public_trips`, the view `booked_trips`, and trip reminders sent by a job every 15 minutes.
    - Android builds two apps from one project, as the flavors `assistant` and `customer`; only the assistant app may use the camera.
    - Shared with the assistant app: `BoraqMobilePage`, `BoraqAvatar`; new `BoraqNote`. Booking functions and rows are shared with the dashboard.
    - Visitors browse freely and sign in only to book. Booking has four steps, with chosen or automatic seats.

21. **Monorepo** (2026-12-29, on branch `monorepo-migration`), option B of the plan the user approved: four apps in `apps/`, and the shared code and test helpers in `packages/`. Only import addresses and configuration changed.
22. **Staff notifications** (2026-12-29, on branch `staff-notifications`): migration 10 tells the company about customer bookings, cancellation requests and payments to confirm, with triggers, so the booking functions stay as they were. The dashboard and the customer app show new notifications at once through Supabase Realtime.

## Next steps

**The user, for the live app** (steps in `docs/database.md`):

1. Push migration 10 (8 and 9 are pushed): `npx supabase db push --dry-run`, then `npx supabase db push`.
2. Deploy both server functions: `npx supabase functions deploy create-staff` and `npx supabase functions deploy create-company-admin`.
3. Create the Super Admin account (`docs/database.md`), sign in to the Super Admin app, add a company with its admin, and sign in to the dashboard as that admin.
4. Sign in and try each screen once: save a bus, a driver, a trip, a booking, an expense and a staff account. Nothing signed in has been tried in the cloud yet.
5. Open the assistant app on the phone (installed 2026-12-26), sign in as an assistant, scan a ticket from a confirmed booking's details, board its passengers, then start and end the trip.
6. Set up SMTP and the two email templates (`docs/database.md`), then register in the customer app with a real address.
7. In the customer app: book, pay, confirm the booking from the dashboard, open the ticket and scan it with the assistant app.

**Before customers use it:** a real payment gateway must replace the trial payment, and both Android apps need a release signing key instead of the test key.

### Open questions for the user

Ask these at the start of the next session:

1. Is SMTP set up, and does the 6-digit code arrive?
2. Did pushing migrations 8 and 9, deploying the two functions and the signed-in tries work? Any errors?
3. Did the assistant app and the customer app work on the phone?

## Architecture

```
apps/
  admin/        the dashboard, package `boraq_project`: lib/app, lib/features, main.dart
  super_admin/  lib/super_admin, main.dart
  assistant/    lib/assistant, main.dart, Android project
  customer/     lib/customer, main.dart, Android project
packages/
  boraq_shared/        lib/core (theme, forms, widgets, navigation, formatting, seating, session),
                       lib/app (BoraqApp, Supabase settings), fonts, and the files of lib/features
                       that two or more apps use
  boraq_test_support/  test helpers for every package
supabase/  docs/  tools/monorepo/
```

A feature has three layers: `domain` (entities, repository contracts, use cases, no Flutter), `data` (Supabase and demo repositories, repository provider) and `presentation` (`<feature>_providers.dart`, screen, forms, widgets). The other three apps have the same layers inside `lib/<app>`.

- **Packages:** an app never imports another app. Code that a second app needs moves to `boraq_shared`, under the same path. Inside a package imports are relative; from outside, `package:boraq_shared/...`. Every package is listed in the root `pubspec.yaml`, and there is one `pubspec.lock`. Each app lists the shared fonts in its own `pubspec.yaml`.
- **Widgets:** import `package:material_ui/material_ui.dart`, never `flutter/material`.
- **Riverpod:** an `AsyncNotifier` loads the data and holds its changes, a `Notifier` holds the filter, and a `Provider` gives the visible rows. A failed reload after a successful save must not be reported as a failed save. Automatic retry is off; screens use `BoraqAsyncView`.
- **go_router (dashboard, paths in `apps/admin`):** `lib/app/boraq_router.dart`. For a new screen, add it to `AdminDestination` and its route there. Give `lib/main_demo.dart` and `test/support/test_app.dart` a demo repository for it. Wrap its content in `BoraqPage`.
- **reactive_forms:** use the fields in `lib/core/forms` of `boraq_shared`; the package's own widgets ignore this theme. Errors appear on submitting (`markAllAsTouched`). Saving goes through the `FormSubmission` mixin.
- **Notifications:** the database creates them, never an app. `NotificationsRepository.watchArrivals` says when to load again; a failed connection only means that they appear on the next load.
- **Four apps:** `BoraqApp` holds what they share and takes the router and theme. `SupabaseAuthRepository(roles:)` decides who may sign in. Each mobile app has its own Android project with one flavor, named after the app. Both use `BoraqTheme.mobile`.
- **Customer app:** `ensureSignedIn(context, ref)` guards an action that needs an account, and `finishSignIn(context)` returns to it. `UnavailableNote` and `showUnavailable` (`widgets/unavailable_feature.dart`) say that a feature of the design is not available.
- **Time:** show and enter times in Syria time (`lib/core/time/syria_time.dart` in `boraq_shared`).
- **Permissions:** `AdminSession` hides actions, but the database enforces the rules.
- **Tests:** build the app with `testApp(...)` from `test/support/test_app.dart`; the assistant app with `assistantApp(...)` from `test/support/assistant_app.dart`; the Super Admin app with `superAdminApp(...)` from `test/support/super_admin_app.dart`; the customer app with `customerApp(...)` from `test/support/customer_app.dart`; each in its own app. Test Supabase repositories against `FakeSupabase`, from `boraq_test_support`.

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
- A company is active, stopping (`accepts_bookings` false) or inactive. A stopping company can still pay, review, change seats, board and finish trips; visitors are not offered its trips.
- A company may have several admins. An admin is replaced by adding a new one and deactivating the old one.
- Super Admin counts: staff are employees and assistants; trips today leave out cancelled ones; bookings this month leave out rejected and cancelled ones.
- Left out of the Super Admin designs because the SRS does not have them: company email, companies under review, approved routes, USD, platform settings, drivers as users, forgotten password.
- Trip reminders go to the customers of confirmed bookings, inside the app; a trip moved to another time is announced again.
- A booking has one QR ticket for all its passengers, valid once the company confirms. A customer can change seats until the trip starts, but not passenger data.
- A customer only asks for a cancellation; the company decides. A confirmed booking is not refunded, and the app says so before the request is sent.
- Said to be unavailable in the customer app, because the SRS does not have them: live tracking, refunds for confirmed bookings, real payment, other currencies, a ticket per passenger, editing passengers, changing the email.
- Seat column 1 is on the left, facing forward.

## Design

The customer app's mockups are in `C:\Users\AliHlyl\Desktop\Boraq System\design ui ux\Customers UI UX Screens`.

The Super Admin app's mockups are in `C:\Users\AliHlyl\Desktop\Boraq System\design ui ux\Super_admin_Screens`.

The assistant app's mockups are in `C:\Users\AliHlyl\Desktop\Boraq System\design ui ux\ui ux assistant app`.

Tokens live in `packages/boraq_shared/lib/core/theme/boraq_theme.dart`. Use them; do not write colours or sizes by hand.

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
