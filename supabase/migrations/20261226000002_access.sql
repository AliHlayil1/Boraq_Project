-- Who may read and write what. Bookings, passengers, payments and trip
-- statuses change only through the functions in the next migration.

-- Supabase grants everything on new objects to the API roles; start closed.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public
  revoke execute on functions from public, anon, authenticated;
alter default privileges revoke execute on functions from public;

grant usage on schema private to anon, authenticated;

-- The helpers read as their owner, so policies do not trigger each other.

-- The caller's role, or null when the account or its company is deactivated.
create function private.caller_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select profile.role
    from public.profiles as profile
    left join public.companies as company on company.id = profile.company_id
   where profile.id = auth.uid()
     and profile.is_active
     and coalesce(company.is_active, true);
$$;

-- The caller's company when they hold one of `roles` in it, else null.
create function private.company_as(variadic roles text[])
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select company_id
    from public.profiles
   where id = auth.uid()
     and private.caller_role() = any (roles);
$$;

create function private.trip_company(p_trip_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select company_id from public.trips where id = p_trip_id;
$$;

create function private.trip_is_public(p_trip_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
      from public.trips as trip
      join public.companies as company on company.id = trip.company_id
     where trip.id = p_trip_id
       and trip.status = 'scheduled'
       and trip.departure_time > now()
       and company.is_active
  );
$$;

create function private.customer_has_booking_on(p_trip_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.caller_role() = 'customer' and exists (
    select 1 from public.bookings
     where trip_id = p_trip_id and user_id = auth.uid()
  );
$$;

-- The customer who owns the booking, or office staff of its company.
create function private.can_read_booking(p_booking_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
      from public.bookings as booking
      join public.trips as trip on trip.id = booking.trip_id
     where booking.id = p_booking_id
       and (
         (booking.user_id = auth.uid() and private.caller_role() = 'customer')
         or trip.company_id = private.company_as('company_admin', 'employee')
       )
  );
$$;

-- Whether the caller is the assistant for a confirmed booking's trip.
create function private.assists_booking(p_booking_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.caller_role() = 'assistant' and exists (
    select 1
      from public.bookings as booking
      join public.trips as trip on trip.id = booking.trip_id
     where booking.id = p_booking_id
       and booking.status = 'confirmed'
       and trip.assistant_id = auth.uid()
  );
$$;

grant execute on all functions in schema private to anon, authenticated;

alter table public.companies enable row level security;
alter table public.profiles enable row level security;
alter table public.drivers enable row level security;
alter table public.buses enable row level security;
alter table public.trips enable row level security;
alter table public.trip_rest_stops enable row level security;
alter table public.bookings enable row level security;
alter table public.passengers enable row level security;
alter table public.payments enable row level security;
alter table public.expenses enable row level security;
alter table public.notifications enable row level security;

-- Companies
grant select on public.companies to anon, authenticated;
grant insert (name, logo_url, phone, city), update (name, logo_url, phone, city, is_active)
  on public.companies to authenticated;

create policy "Anyone reads active companies" on public.companies
  for select using (is_active);
create policy "Super admin reads companies" on public.companies
  for select to authenticated
  using ((select private.caller_role()) = 'super_admin');
create policy "Super admin adds companies" on public.companies
  for insert to authenticated
  with check ((select private.caller_role()) = 'super_admin');
create policy "Super admin edits companies" on public.companies
  for update to authenticated
  using ((select private.caller_role()) = 'super_admin');

-- Profiles
grant select, update (full_name, phone, national_id) on public.profiles to authenticated;

create policy "Users read their profile" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "Company admin reads company accounts" on public.profiles
  for select to authenticated
  using (company_id = (select private.company_as('company_admin')));
create policy "Employees read trip assistants" on public.profiles
  for select to authenticated
  using (role = 'assistant' and company_id = (select private.company_as('employee')));
create policy "Super admin reads company admins" on public.profiles
  for select to authenticated
  using (role = 'company_admin' and (select private.caller_role()) = 'super_admin');
create policy "Users edit their profile" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()) and (select private.caller_role()) is not null);

-- Drivers
grant select,
  insert (company_id, full_name, phone, national_id, license_number, is_active),
  update (full_name, phone, national_id, license_number, is_active)
  on public.drivers to authenticated;

create policy "Office staff read drivers" on public.drivers
  for select to authenticated
  using (company_id = (select private.company_as('company_admin', 'employee')));
create policy "Company admin adds drivers" on public.drivers
  for insert to authenticated
  with check (company_id = (select private.company_as('company_admin')));
create policy "Company admin edits drivers" on public.drivers
  for update to authenticated
  using (company_id = (select private.company_as('company_admin')));

-- Buses
grant select,
  insert (company_id, name, plate_number, total_seats, seat_layout, is_active),
  update (name, plate_number, total_seats, seat_layout, is_active)
  on public.buses to authenticated;

create policy "Company staff read buses" on public.buses
  for select to authenticated
  using (
    company_id = (select private.company_as('company_admin', 'employee', 'assistant'))
  );
create policy "Company admin adds buses" on public.buses
  for insert to authenticated
  with check (company_id = (select private.company_as('company_admin')));
create policy "Company admin edits buses" on public.buses
  for update to authenticated
  using (company_id = (select private.company_as('company_admin')));

-- Trips: the bus, driver and status are deliberately not updatable.
grant select,
  insert (
    company_id, bus_id, driver_id, assistant_id, origin_city, destination_city,
    departure_time, arrival_time, price_syp
  ),
  update (
    assistant_id, origin_city, destination_city, departure_time, arrival_time, price_syp
  )
  on public.trips to authenticated;

create policy "Office staff read trips" on public.trips
  for select to authenticated
  using (company_id = (select private.company_as('company_admin', 'employee')));
create policy "Assistants read assigned trips" on public.trips
  for select to authenticated
  using (
    assistant_id = (select auth.uid()) and (select private.caller_role()) = 'assistant'
  );
create policy "Customers read trips they booked" on public.trips
  for select to authenticated
  using (private.customer_has_booking_on(id));
create policy "Company admin adds trips" on public.trips
  for insert to authenticated
  with check (company_id = (select private.company_as('company_admin')));
create policy "Company admin edits trips" on public.trips
  for update to authenticated
  using (company_id = (select private.company_as('company_admin')));

-- Rest stops are visible with their trip, and change only before it starts.
grant select on public.trip_rest_stops to anon, authenticated;
grant insert (trip_id, position, name, duration_minutes), delete
  on public.trip_rest_stops to authenticated;

create policy "Anyone reads stops of upcoming trips" on public.trip_rest_stops
  for select using (private.trip_is_public(trip_id));
create policy "Stops are readable with their trip" on public.trip_rest_stops
  for select to authenticated
  using (exists (select 1 from public.trips where id = trip_id));
create policy "Company admin adds stops" on public.trip_rest_stops
  for insert to authenticated
  with check (
    exists (
      select 1 from public.trips
       where id = trip_id
         and status = 'scheduled'
         and company_id = (select private.company_as('company_admin'))
    )
  );
create policy "Company admin removes stops" on public.trip_rest_stops
  for delete to authenticated
  using (
    exists (
      select 1 from public.trips
       where id = trip_id
         and status = 'scheduled'
         and company_id = (select private.company_as('company_admin'))
    )
  );

-- Bookings, passengers and payments are read-only here.
grant select on public.bookings, public.passengers, public.payments to authenticated;

create policy "Customers and office staff read bookings" on public.bookings
  for select to authenticated using (private.can_read_booking(id));
create policy "Customers and office staff read passengers" on public.passengers
  for select to authenticated using (private.can_read_booking(booking_id));
create policy "Assistants read passengers of assigned trips" on public.passengers
  for select to authenticated using (private.assists_booking(booking_id));
create policy "Customers and office staff read payments" on public.payments
  for select to authenticated using (private.can_read_booking(booking_id));

-- Expenses
grant select, delete,
  insert (trip_id, type, amount, description, recorded_on),
  update (type, amount, description, recorded_on)
  on public.expenses to authenticated;

create policy "Company admin manages expenses" on public.expenses
  for all to authenticated
  using (private.trip_company(trip_id) = (select private.company_as('company_admin')));

-- Notifications
grant select, update (is_read) on public.notifications to authenticated;

create policy "Users read their notifications" on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));
create policy "Users mark their notifications" on public.notifications
  for update to authenticated using (user_id = (select auth.uid()));

-- What visitors browse. It runs as its owner on purpose, and exposes only
-- these columns: never drivers, staff or passengers.
create view public.public_trips as
select
  trip.id,
  trip.number,
  trip.company_id,
  company.name as company_name,
  company.logo_url as company_logo_url,
  bus.name as bus_name,
  trip.origin_city,
  trip.destination_city,
  trip.departure_time,
  trip.arrival_time,
  trip.price_syp,
  trip.seat_layout,
  jsonb_array_length(trip.seat_layout -> 'seats') as total_seats,
  array(
    select passenger.seat_number
      from public.passengers as passenger
     where passenger.trip_id = trip.id and passenger.seat_number is not null
     order by passenger.seat_number
  ) as reserved_seats
from public.trips as trip
join public.companies as company on company.id = trip.company_id
join public.buses as bus on bus.id = trip.bus_id
where trip.status = 'scheduled'
  and trip.departure_time > now()
  and company.is_active;

revoke all on public.public_trips from anon, authenticated;
grant select on public.public_trips to anon, authenticated;
