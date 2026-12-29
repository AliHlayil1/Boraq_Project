# Boraq database

The migrations in `supabase/migrations` implement the SRS. They are tested on a local PostgreSQL 17 (PGlite), and all nine are pushed to the cloud project. There, requests from visitors have been checked; requests from signed-in staff have not.

## Test

```
cd supabase/tests
npm install
npm test
```

PGlite has one connection, so two bookings arriving at the same instant are not tested. Two things protect that case: `create_booking` locks the trip, and a unique index refuses a duplicate seat (the index is tested).

## Deploy to Supabase cloud

Run these from the project folder. `<project-ref>` is the code in the dashboard address, `supabase.com/dashboard/project/<project-ref>`.

```
npx supabase login
npx supabase link --project-ref <project-ref>
npx supabase db push --dry-run
npx supabase db push
```

`--dry-run` lists the migrations without applying them; expect the files not pushed yet from `supabase/migrations`. Use a new, empty project: the first migration stops if tables such as `companies` already exist.

### Create the first company

`supabase/setup/first_company.sql` creates a company with its administrator, an assistant, a bus and a driver. The steps are at the top of the file. That is enough to sign in and schedule a trip.

### Create the Super Admin

Needed for the Super Admin app only. Add the user under Authentication > Users, then run:

```sql
update public.profiles set role = 'super_admin'
where id = (select id from auth.users where email = '<their email>');
```

Accounts created before the push have no profile, so create users after it.

Once a migration has been pushed, never edit its file. Add a new one with `npx supabase migration new <name>`.

The app needs only the project URL and the public (anon or publishable) key. Never put the `service_role` or secret key in the app. Creating staff accounts needs that key, so the server function `create-staff` does it.

### Deploy the staff function

The employees screen creates accounts through `supabase/functions/create-staff`. Its keys are provided by the platform. Deploy it once, and again after each change:

```
npx supabase functions deploy create-staff
```

The Super Admin app creates company admins, and new companies with their first admin, through `supabase/functions/create-company-admin`:

```
npx supabase functions deploy create-company-admin
```

Their rules (`create_staff.js`, `create_company_admin.js`) are covered by `npm test`. The server around `create_staff.js` (`index.ts`) was type-checked and answered locally; the one around `create_company_admin.js` is a copy of it that has not been run. Neither has reached a real project.

### Emails to customers

The customer app confirms a new account and replaces a forgotten password with a 6-digit code. Supabase's own email service sends only to members of the project's team, and only a few an hour, so real customers need an SMTP service:

1. Under Authentication, open the email settings and turn on custom SMTP with the details from the email provider.
2. Keep "Confirm email" on, and set the length of the email code to 6.
3. In the templates "Confirm signup" and "Reset password", show the code with `{{ .Token }}`, for example `<p>رمز التأكيد: <b>{{ .Token }}</b></p>`, instead of the link.

### Trip reminders

Migration 9 turns on `pg_cron` where it is available and runs `private.send_trip_reminders()` every 15 minutes. To check it after the push:

```sql
select jobname, schedule, active from cron.job where jobname = 'trip-reminders';
```

### Notifications

Migration 10 tells the company about its customers and lets the apps show new notifications at once, through Supabase Realtime. To check it after the push:

```sql
select tablename from pg_publication_tables where pubname = 'supabase_realtime';
```

`notifications` must be listed. If it is not, turn it on under Database > Publications > `supabase_realtime`; without it, notifications still appear when a screen opens or the page is reloaded.

| Event | Who is told |
| --- | --- |
| A customer books | The customer; the admin and employees of the company |
| A customer pays, and the booking waits for confirmation | The admin |
| A customer asks to cancel | The admin and employees |
| The company confirms or rejects a booking, or cancels a trip | The customer |
| 24 and 3 hours before departure | The customer |

## Differences from the first schema document

The user decided on 2026-12-25 and 2026-12-26 that the SRS wins where the documents differ.

| Change | Reason |
| --- | --- |
| New tables `payments`, `expenses`, `notifications`, `trip_rest_stops` | SRS 6.3, 9.4, 12, 13.2 |
| No USD prices or booking currency | SRS 9.2 |
| Assistant, arrival time and passenger national ID required; driver license optional | SRS 5, 6.1, 8.1 |
| Trip status `ongoing` instead of `in_progress`; `started_at` and `ended_at` | SRS 6.4, 11 |
| Booking status `rejected` with a reason; `cancellation_requested_at` | SRS 8.3, 8.5 |
| `profiles.is_active` | SRS 2.1, 2.2, 3.2 |

## Additions that neither document defines

- `trips.number` and `bookings.number`, for readable references such as `#TRP-12`.
- `trips.seat_layout`, a copy of the bus layout. A layout change reaches only trips with no seats sold, so sold seats keep their meaning (SRS 4.2).
- `bookings.source`, because customer and office bookings follow different rules.
- A trip's cities cannot change while it has active bookings.
- Cancelling a trip cancels its bookings, frees their seats and refunds the paid ones in full (user's decision, 2026-12-26).
- `companies.accepts_bookings`. Deactivating a company clears it at once; `is_active` follows only when the company has no ongoing trip and no scheduled trip with pending or confirmed bookings (user's decision, 2026-12-27). Both change only through `deactivate_company` and `activate_company`.
- `booked_trips`, a view of the trips a customer has booked, in every status and with the company's phone. `public_trips` shows only coming trips.
- `bookings.reminded_hours`, the last reminder sent (24 or 3 hours before departure; user's decision, 2026-12-27). Moving the trip clears it.
- Office staff can change the seats of office bookings, because those customers may have no account.
- Unpaid bookings keep their seats until an admin rejects them (user's decision, 2026-12-26).

## Who can do what

| Role | Access |
| --- | --- |
| Visitor | Active companies, upcoming trips with free and reserved seats, rest stops |
| Customer | The above, plus their own bookings with their trips, payments and notifications |
| Assistant | Assigned trips with the driver's name and phone, their confirmed passengers, scanning, boarding, start and end |
| Employee | Reads trips, buses, drivers, bookings and payments; creates office bookings |
| Company Admin | Everything in their company, including reviews, refunds, expenses and staff activation |
| Super Admin | Companies and company admin accounts with their emails; counts per company through `platform_overview`, never other people's names or money |

The SRS does not list employee permissions; the user confirmed that row on 2026-12-26.

## Open points

- **Cancelling a confirmed booking does not refund it**, because SRS 1.5 excludes that. A paid booking still under review must be rejected instead, which refunds it.
- **The mock payment lets the caller choose success or failure.** It must be replaced before real money is involved.
- **Trip reminders** were tested locally as a function; the schedule itself runs only in the cloud and was not tested.
- **Live notifications** were tested locally against a stand-in for Supabase Realtime, not in the cloud.
- **The answer to a cancellation request** sends the customer no notification; SRS 13.3 does not list it.
