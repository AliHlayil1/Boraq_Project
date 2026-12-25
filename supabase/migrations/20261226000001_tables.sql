-- Boraq tables, following the SRS where it differs from the first schema draft.

create schema private;

-- Whether a layout lists exactly `total` seats with unique numbers and places.
create function private.seat_layout_is_valid(layout jsonb, total integer)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  valid boolean;
begin
  select count(*) = total
     and count(distinct btrim(seat ->> 'number')) = total
     and count(distinct ((seat ->> 'row')::integer, (seat ->> 'column')::integer)) = total
     and bool_and(
       btrim(seat ->> 'number') <> ''
       and (seat ->> 'row')::integer between 1 and (layout ->> 'rows')::integer
       and (seat ->> 'column')::integer between 1 and (layout ->> 'columns')::integer
     )
    into valid
    from jsonb_array_elements(layout -> 'seats') as seat;
  return coalesce(valid, false);
exception
  when data_exception then return false;
end;
$$;

create table public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null check (btrim(name) <> ''),
  logo_url text,
  phone text,
  city text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  company_id uuid references public.companies (id),
  full_name text not null,
  phone text,
  national_id text,
  role text not null default 'customer' check (
    role in ('super_admin', 'company_admin', 'employee', 'assistant', 'customer')
  ),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, company_id),
  constraint profiles_company_matches_role check (
    (role in ('super_admin', 'customer')) = (company_id is null)
  )
);

create table public.drivers (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id),
  full_name text not null check (btrim(full_name) <> ''),
  phone text not null check (btrim(phone) <> ''),
  national_id text,
  license_number text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, company_id)
);

create table public.buses (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies (id),
  name text not null check (btrim(name) <> ''),
  plate_number text not null check (btrim(plate_number) <> ''),
  total_seats integer not null check (total_seats > 0),
  seat_layout jsonb not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (id, company_id),
  unique (company_id, plate_number),
  constraint buses_seat_layout_valid check (
    private.seat_layout_is_valid(seat_layout, total_seats)
  )
);

create table public.trips (
  id uuid primary key default gen_random_uuid(),
  -- Shown to people as #TRP-<number>.
  number bigint generated always as identity unique,
  company_id uuid not null references public.companies (id),
  bus_id uuid not null,
  driver_id uuid not null,
  assistant_id uuid not null,
  origin_city text not null check (btrim(origin_city) <> ''),
  destination_city text not null check (btrim(destination_city) <> ''),
  departure_time timestamptz not null,
  arrival_time timestamptz not null,
  price_syp numeric(12, 2) not null check (price_syp > 0),
  -- The bus layout when seats were first sold, so later changes to the bus
  -- never alter the meaning of a passenger's seat.
  seat_layout jsonb not null,
  status text not null default 'scheduled' check (
    status in ('scheduled', 'ongoing', 'completed', 'cancelled')
  ),
  started_at timestamptz,
  ended_at timestamptz,
  created_at timestamptz not null default now(),
  -- Composite keys keep a trip's bus, driver and assistant in its company.
  foreign key (bus_id, company_id) references public.buses (id, company_id),
  foreign key (driver_id, company_id) references public.drivers (id, company_id),
  foreign key (assistant_id, company_id) references public.profiles (id, company_id),
  constraint trips_cities_differ check (origin_city <> destination_city),
  constraint trips_arrival_after_departure check (arrival_time > departure_time)
);

create table public.trip_rest_stops (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  position integer not null check (position > 0),
  name text not null check (btrim(name) <> ''),
  duration_minutes integer not null check (duration_minutes > 0),
  unique (trip_id, position)
);

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  -- Shown to people as #BRQ-<number>.
  number bigint generated always as identity unique,
  trip_id uuid not null references public.trips (id),
  -- The customer's account; null for office customers without one.
  user_id uuid references public.profiles (id),
  created_by uuid not null references public.profiles (id),
  source text not null check (source in ('customer', 'office')),
  passengers_count integer not null check (passengers_count between 1 and 6),
  total_amount numeric(12, 2) not null check (total_amount >= 0),
  status text not null default 'pending' check (
    status in ('pending', 'confirmed', 'rejected', 'cancelled')
  ),
  rejection_reason text,
  cancellation_requested_at timestamptz,
  -- Random and unrelated to any personal data.
  qr_token uuid not null unique default gen_random_uuid(),
  created_at timestamptz not null default now(),
  unique (id, trip_id),
  constraint bookings_rejection_has_reason check (
    (status = 'rejected') = (rejection_reason is not null)
    and btrim(rejection_reason) <> ''
  )
);

create table public.passengers (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null,
  trip_id uuid not null,
  full_name text not null check (btrim(full_name) <> ''),
  phone text not null check (btrim(phone) <> ''),
  national_id text not null check (btrim(national_id) <> ''),
  -- Null only once a rejected or cancelled booking has released the seat.
  seat_number text,
  is_boarded boolean not null default false,
  created_at timestamptz not null default now(),
  foreign key (booking_id, trip_id) references public.bookings (id, trip_id)
);

create unique index passengers_trip_seat_key
  on public.passengers (trip_id, seat_number)
  where seat_number is not null;

-- One row per payment attempt.
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings (id),
  method text not null check (method in ('cash', 'electronic')),
  amount numeric(12, 2) not null check (amount >= 0),
  status text not null default 'pending' check (
    status in ('pending', 'paid', 'failed', 'refunded')
  ),
  created_at timestamptz not null default clock_timestamp(),
  updated_at timestamptz not null default clock_timestamp()
);

create unique index payments_one_active_per_booking
  on public.payments (booking_id)
  where status <> 'failed';

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id),
  type text not null check (btrim(type) <> ''),
  amount numeric(12, 2) not null check (amount > 0),
  description text not null check (btrim(description) <> ''),
  recorded_on date not null default current_date,
  created_at timestamptz not null default now()
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  content text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default clock_timestamp()
);

create index on public.profiles (company_id);
create index on public.drivers (company_id);
create index on public.trips (company_id, departure_time);
create index on public.trips (departure_time) where status = 'scheduled';
create index on public.trips (bus_id);
create index on public.trips (driver_id);
create index on public.trips (assistant_id);
create index on public.bookings (trip_id);
create index on public.bookings (user_id);
create index on public.bookings (created_by);
create index on public.passengers (booking_id);
create index on public.payments (booking_id);
create index on public.expenses (trip_id);
create index on public.notifications (user_id, created_at desc);
