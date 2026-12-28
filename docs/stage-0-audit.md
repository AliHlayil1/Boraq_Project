# Stage 0: Project audit and requirements mapping

Date: 2026-12-26. No code was changed in this stage.

Sources: `Boraq_SRS_v1.md` (SRS), `Complete_Boraq_Database_Schema.md` (schema), `writing-block.md` (prompt), the `boraq_1` to `boraq_13` designs, and the Flutter project.

**Outcome: the audit is complete.**

**Decision, 2026-12-26:** the user asked for the system to stay as close as possible to the SRS, so the SRS wins every conflict in section 2. Section 1 describes the project at the time of the audit. Since then the database (Stage 1A, see `database.md`) and items 1, 2, 3 and 5 of section 6 have been done.

## 1. Current state

| Area | State |
| --- | --- |
| Architecture | Feature folders with `domain`, `data` and `presentation`; `ChangeNotifier` controllers; repositories chosen in `lib/app/boraq_app.dart`. Suitable to keep. |
| Shared parts | RTL shell, sidebar, top bar, theme, table, filter tabs, menu, cards, badges, page header, loading/error message, empty state, formatters. |
| Dashboard | Built on demo data. |
| Trips | List, filters, create, edit, cancel and rest stops, on demo data. No trip details page and no expenses. |
| Other ten sidebar screens | Not built; they show a "coming soon" message. |
| Backend | None. No Supabase package, configuration, SQL, RLS, sign-in or role checks. |
| Customer app, assistant app, Super Admin screens | Not started, and no designs were supplied. |
| Checks | Last run 2026-12-25: 65 tests passed, no analyzer issues. Not rerun, because no code changed. |
| Version control | The project is not a git repository. |

## 2. Conflicts between the documents

The prompt says the SRS is the only source of business rules, and also fixes seven tables. Both cannot hold: the SRS requires data that the seven tables cannot store.

| # | Topic | SRS | Schema and prompt |
| --- | --- | --- | --- |
| C1 | Payments | Separate table with its own `payment_id`; pending, paid, failed, refunded (9.4, rule 16) | Fields in `bookings`; no refunded state |
| C2 | Expenses | Separate records with type, amount, description and date (12, rule 16) | One total in `trips.expenses` |
| C3 | Notifications | Separate table, in-app only; email and push excluded (13) | No table; the prompt approves in-app, email and push |
| C4 | Rest stops | Name and duration for each trip (6.3) | Excluded |
| C5 | Currency | SYP only (9.2, rule 17) | SYP and USD |
| C6 | Booking rejection | Reason required, full refund (8.3, 9.5) | No rejected state or reason column |
| C7 | Cancellation request | Customer asks, admin approves (8.5) | Nowhere to record the request |
| C8 | Assistant on a trip | Required (6.1) | Optional |
| C9 | Staff activation | Admin accounts, employees and assistants can be deactivated (2.1, 3.2) | `profiles` has no active flag |
| C10 | Trip start and end | Timestamps recorded (11) | No columns |
| C11 | Passenger national ID | Required (8.1) | Optional |
| C12 | Driver license | Optional (5) | Required |
| C13 | Expected arrival | Entered for every trip (6.1) | Optional |
| C14 | Who makes office bookings | Company Admin (8.4) | Manager or employee |

C4 and C5 were decided by the user on 2026-12-25: SYP only, and follow the SRS for rest stops. The prompt states the opposite of both.

The schema and prompt both refer to a "simplified" scope. The SRS on disk is marked "Version 1.0, Draft for review" and is not simplified, so it may not be the version the schema was written from.

## 3. Missing information

- **Employee permissions:** the SRS says all employees have the same permissions but never lists them. RLS policies cannot be written without that list.
- **Readable numbers:** the designs show `#TRP-401` and `#BRQ-9421`. Neither document defines such a number; the schema has only UUIDs.
- **Company Admin notifications:** the SRS lists events for customers only.
- **Company settings:** the SRS gives company management to the Super Admin and describes no settings page.
- **Changing a bus layout:** the SRS forbids damaging existing bookings but does not say how. Suggested rule: block layout changes while the bus has unfinished trips with bookings.
- **Trip edits after booking:** the SRS locks the bus and driver but says nothing about changing cities, times or price once seats are booked.

## 4. Requirements, screens, tables and stages

Tables marked * exist only in the SRS.

| Screen (design) | SRS | Tables | Status | Depends on | Stage |
| --- | --- | --- | --- | --- | --- |
| Sign-in (none) | 2, 3.2, 16.1 | `profiles`, `auth.users` | Missing | Database | 1 |
| Dashboard (`boraq_2`) | 14 | `trips`, `bookings`, `passengers`, `payments`*, `expenses`* | Demo | Stages 2 to 6 | 8 |
| Trips (`boraq_3`) | 6, 12 | `trips`, `trip_rest_stops`*, `expenses`*, `buses`, `drivers`, `profiles` | Partial, demo | Stage 1 | 2 |
| Bookings (`boraq_4`) | 8, 9, 10.1 | `bookings`, `payments`*, `passengers`, `trips` | Missing | Stages 2, 3 | 5 |
| Buses (`boraq_5`) | 4 | `buses` | Missing | Stage 1 | 3 |
| Passengers (`boraq_6`) | 4.3, 8.1, 8.2 | `passengers`, `bookings` | Missing | Stages 3, 5 | 6 |
| Drivers (`boraq_7`) | 5 | `drivers` | Missing | Stage 1 | 4 |
| Employees (`boraq_8`) | 2.2 to 2.4, 3.2 | `profiles`, `auth.users` | Missing | Stage 1 | 7 |
| Payments (`boraq_9`) | 9 | `payments`* or `bookings` | Missing | Stage 5 | 5 |
| Expenses (`boraq_10`) | 12 | `expenses`* or `trips` | Missing | Stage 2 | 2 |
| Reports (`boraq_11`) | 14 | Same as the dashboard | Missing | Stages 2 to 6 | 8 |
| Notifications (`boraq_12`) | 13 | `notifications`* | Missing | Stage 5 | 9 |
| Settings (`boraq_13`) | None | `companies` | Missing | Decision needed | 9 |
| Super Admin (none) | 2.1, 3.1 | `companies`, `profiles` | Missing | Scope decision | None assigned |
| Customer app (none) | 7, 8, 9, 10.1, 13.3 | Most | Missing | Scope decision | None assigned |
| Assistant app (none) | 10, 11 | `trips`, `bookings`, `passengers` | Missing | Scope decision | None assigned |

Acceptance criteria 1, 8 to 13, 19, 20 and part of 23 need the screens or apps in the last three rows.

## 5. Design elements with no basis in the SRS

These should be left out unless the SRS is extended.

| Screen | Elements |
| --- | --- |
| Dashboard | Activity feed (no activity log exists) |
| Trips | Approved routes, distances, active route count, trips per day, "boarding" and "on time" labels |
| Bookings | Separate ticket numbers such as `#TK-8841` |
| Buses | Categories, maintenance state, inspection dates, permanently assigned driver |
| Passengers | Standalone passenger directory, "add passenger", VIP classes, home city |
| Drivers | Assigned bus, years of experience, leave, shifts |
| Employees | Job titles, branches, leave, custom permissions |
| Payments | USD totals |
| Expenses | Approval states, invoice numbers, expenses not linked to a trip, USD |
| Notifications | Maintenance, invoice approval and trip arrival alerts |
| Settings | Branches, default currency, company email |

## 6. Existing code that needs correcting

1. **Trip statuses:** the trips table shows "جاري الصعود" and "في الموعد", worked out with a 30-minute rule that is not in the SRS. It should show the four SRS statuses. The dashboard has the same labels.
2. **Approved routes:** the section, the distances and the route-based price and arrival suggestions have no basis in the SRS or schema.
3. **Bus model:** the code has a `model` field; the schema has `name`.
4. **Status name:** the code and SRS say `ongoing`; the schema says `in_progress`. Naming only.
5. **Trip details and expenses:** both are required and missing.
6. **Dashboard:** the activity feed has no data source, and its trips are unrelated to the trips screen's data.

## 7. Proposed stages

| Stage | Work | Model |
| --- | --- | --- |
| 1A (added) | Update the schema document, then write migrations, constraints, database functions and RLS policies, with company-isolation tests | Opus |
| 1B | Supabase connection, sign-in, session and role checks; move the shell onto the real session | Opus for design, Sonnet to build |
| 2 | Finish trips: SRS statuses, details, expenses, real data; remove the unsupported parts | Sonnet |
| 3 | Buses and the seat layout editor | Sonnet |
| 4 | Drivers | Sonnet |
| 5 | Bookings and payments, including rejection, refund and QR code | Opus for logic, Sonnet to build |
| 6 | Passengers and seats inside bookings | Opus for logic, Sonnet to build |
| 7 | Employees and assistants | Sonnet |
| 8 | Dashboard and reports | Opus for metrics, Sonnet to build |
| 9 | In-app notifications; settings only if approved | Sonnet |
| 10 | Final audit | Opus |

Changes from the prompt's order:

- **1A is new.** No stage in the prompt creates the database, and every later stage needs it.
- **Office bookings need seats.** Stage 5 cannot save a valid booking without passengers and seats, so the seat rules and tables come in 1A and the basic seat picker in Stage 5. Stage 6 then covers passenger lists, seat changes and boarding status.

Metric definitions to approve in Stage 8: revenue is paid amounts minus refunds; occupancy is assigned seats divided by total seats on trips that are not cancelled.
