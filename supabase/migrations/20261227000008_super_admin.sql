-- The Super Admin app (SRS 2.1, 3.1, 3.2).
--
-- Decided on 2026-12-27: deactivating a company stops its new bookings at once.
-- Its staff keep working until the trips people have booked are over; only then
-- can the company be deactivated completely.
alter table public.companies
  add column accepts_bookings boolean not null default true;
update public.companies set accepts_bookings = false where not is_active;

-- The status changes only through the functions below.
revoke update (is_active) on public.companies from authenticated;

-- What still keeps a company from being deactivated.
create function private.company_commitments(
  p_company_id uuid,
  out ongoing_trips integer,
  out booked_trips integer,
  out open_bookings integer
)
language sql
stable
security definer
set search_path = ''
as $$
  select count(*) filter (where trip.status = 'ongoing'),
         count(*) filter (where trip.status = 'scheduled' and active.bookings > 0),
         coalesce(sum(active.bookings), 0)
    from public.trips as trip
   cross join lateral (
     select count(*) as bookings
       from public.bookings
      where trip_id = trip.id and status in ('pending', 'confirmed')
   ) as active
   where trip.company_id = p_company_id and trip.status in ('scheduled', 'ongoing');
$$;

-- Stops new bookings, and deactivates the company when nothing is left to
-- finish. Returns whether it is now deactivated.
create function public.deactivate_company(p_company_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_open record;
begin
  if private.caller_role() is distinct from 'super_admin' then
    raise exception 'not_allowed';
  end if;
  -- Waits for bookings in progress, so the count below includes them.
  update public.companies set accepts_bookings = false where id = p_company_id;
  if not found then
    raise exception 'company_not_found';
  end if;
  select * into v_open from private.company_commitments(p_company_id);
  if v_open.ongoing_trips > 0 or v_open.booked_trips > 0 then
    return false;
  end if;
  update public.companies set is_active = false where id = p_company_id;
  return true;
end;
$$;

-- Opens a stopped or deactivated company again, with its bookings.
create function public.activate_company(p_company_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if private.caller_role() is distinct from 'super_admin' then
    raise exception 'not_allowed';
  end if;
  update public.companies
     set is_active = true, accepts_bookings = true
   where id = p_company_id;
  if not found then
    raise exception 'company_not_found';
  end if;
end;
$$;

-- Everything the Super Admin sees: the companies with counts only, and their
-- admins with the email they sign in with. It is one JSON value because the
-- API cuts longer lists of rows short.
create function public.platform_overview()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_today date := (now() at time zone 'Asia/Damascus')::date;
begin
  if private.caller_role() is distinct from 'super_admin' then
    raise exception 'not_allowed';
  end if;
  return jsonb_build_object(
    'companies', (
      select coalesce(jsonb_agg(to_jsonb(entry) order by entry.name, entry.id), '[]')
        from (
          select company.id, company.name, company.city, company.phone,
                 company.is_active, company.accepts_bookings, company.created_at,
                 staff.employees, staff.assistants,
                 (select count(*) from public.drivers
                   where company_id = company.id) as drivers,
                 (select count(*) from public.buses
                   where company_id = company.id) as buses,
                 (select count(*) from public.trips
                   where company_id = company.id
                     and status <> 'cancelled'
                     and (departure_time at time zone 'Asia/Damascus')::date = v_today
                 ) as trips_today,
                 (select count(*)
                    from public.bookings as booking
                    join public.trips as trip on trip.id = booking.trip_id
                   where trip.company_id = company.id
                     and booking.status in ('pending', 'confirmed')
                     and date_trunc('month', booking.created_at at time zone 'Asia/Damascus')
                       = date_trunc('month', v_today::timestamp)
                 ) as bookings_this_month,
                 commitments.ongoing_trips, commitments.booked_trips,
                 commitments.open_bookings
            from public.companies as company
           cross join lateral (
             select count(*) filter (where role = 'employee') as employees,
                    count(*) filter (where role = 'assistant') as assistants
               from public.profiles
              where company_id = company.id
           ) as staff
           cross join lateral private.company_commitments(company.id) as commitments
        ) as entry
    ),
    'admins', (
      select coalesce(jsonb_agg(to_jsonb(entry) order by entry.full_name, entry.id), '[]')
        from (
          select profile.id, profile.company_id, profile.full_name, profile.phone,
                 account.email::text as email, profile.is_active
            from public.profiles as profile
            join auth.users as account on account.id = profile.id
           where profile.role = 'company_admin'
        ) as entry
    )
  );
end;
$$;

grant execute on function
  public.deactivate_company, public.activate_company, public.platform_overview
  to authenticated;

-- Trips of a company that takes no bookings are not offered to visitors.
create or replace function private.trip_is_public(p_trip_id uuid)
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
       and company.accepts_bookings
  );
$$;

create or replace view public.public_trips as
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
  and company.is_active
  and company.accepts_bookings;

-- As in migration 3, with the check of `accepts_bookings`.
create or replace function public.create_booking(
  p_trip_id uuid,
  p_passengers jsonb,
  p_payment_method text,
  p_customer_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text := private.caller_role();
  v_is_office boolean := v_role in ('company_admin', 'employee');
  v_customer_id uuid := p_customer_id;
  v_trip public.trips;
  v_count integer;
  v_used text[];
  v_passenger jsonb;
  v_seat text;
  v_booking_id uuid;
  v_paid_now boolean;
  v_accepts_bookings boolean;
begin
  if v_role = 'customer' then
    if p_customer_id is not null then
      raise exception 'not_allowed';
    end if;
    v_customer_id := auth.uid();
  elsif not coalesce(v_is_office, false) then
    raise exception 'not_allowed';
  elsif p_customer_id is not null and not exists (
    select 1 from public.profiles
     where id = p_customer_id and role = 'customer' and is_active
  ) then
    raise exception 'customer_not_found';
  end if;

  if p_payment_method is null
    or p_payment_method not in ('cash', 'electronic')
    or (p_payment_method = 'cash' and not v_is_office)
  then
    raise exception 'payment_method';
  end if;

  if jsonb_typeof(p_passengers) is distinct from 'array' then
    raise exception 'passenger_count';
  end if;
  v_count := jsonb_array_length(p_passengers);
  if v_count not between 1 and 6 then
    raise exception 'passenger_count';
  end if;

  -- Holding the company means that once its bookings are stopped, none that
  -- started earlier can still arrive.
  select accepts_bookings into v_accepts_bookings
    from public.companies
   where id = private.trip_company(p_trip_id)
     for share;

  -- Holding the trip makes concurrent bookings of it take turns.
  select trip.* into v_trip
    from public.trips as trip
    join public.companies as company on company.id = trip.company_id
   where trip.id = p_trip_id
     and trip.status = 'scheduled'
     and trip.departure_time > now()
     and company.is_active
     and (not v_is_office or trip.company_id = private.company_as('company_admin', 'employee'))
     for update of trip;
  if not found then
    raise exception 'trip_unavailable';
  end if;
  if not v_accepts_bookings then
    raise exception 'bookings_stopped';
  end if;

  v_paid_now := v_is_office and p_payment_method = 'cash';
  insert into public.bookings (
    trip_id, user_id, created_by, source, passengers_count, total_amount, status
  )
  values (
    p_trip_id,
    v_customer_id,
    auth.uid(),
    case when v_is_office then 'office' else 'customer' end,
    v_count,
    v_trip.price_syp * v_count,
    case when v_paid_now then 'confirmed' else 'pending' end
  )
  returning id into v_booking_id;

  v_used := array(
    select seat_number from public.passengers
     where trip_id = p_trip_id and seat_number is not null
  );
  -- Seats people chose come first, so automatic allocation avoids them.
  for v_passenger in
    select value from jsonb_array_elements(p_passengers) with ordinality as entry (value, position)
     order by nullif(btrim(value ->> 'seat_number'), '') is null, position
  loop
    if coalesce(btrim(v_passenger ->> 'full_name'), '') = ''
      or coalesce(btrim(v_passenger ->> 'phone'), '') = ''
      or coalesce(btrim(v_passenger ->> 'national_id'), '') = ''
    then
      raise exception 'passenger_incomplete';
    end if;

    v_seat := nullif(btrim(v_passenger ->> 'seat_number'), '');
    if v_seat is null then
      select seat ->> 'number' into v_seat
        from jsonb_array_elements(v_trip.seat_layout -> 'seats')
          with ordinality as entry (seat, position)
       where seat ->> 'number' <> all (v_used)
       order by position
       limit 1;
      if v_seat is null then
        raise exception 'no_seats_left';
      end if;
    elsif not private.layout_has_seat(v_trip.seat_layout, v_seat) then
      raise exception 'seat_unknown';
    elsif v_seat = any (v_used) then
      raise exception 'seat_taken';
    end if;
    v_used := v_used || v_seat;

    insert into public.passengers (
      booking_id, trip_id, full_name, phone, national_id, seat_number
    )
    values (
      v_booking_id,
      p_trip_id,
      btrim(v_passenger ->> 'full_name'),
      btrim(v_passenger ->> 'phone'),
      btrim(v_passenger ->> 'national_id'),
      v_seat
    );
  end loop;

  insert into public.payments (booking_id, method, amount, status)
  values (
    v_booking_id,
    p_payment_method,
    v_trip.price_syp * v_count,
    case when v_paid_now then 'paid' else 'pending' end
  );
  perform private.notify(
    v_customer_id,
    'تم إنشاء الحجز',
    format('حجزك لرحلة %s – %s %s.', v_trip.origin_city, v_trip.destination_city,
      case when v_paid_now then 'مؤكد' else 'مسجّل بانتظار التأكيد' end)
  );
  return v_booking_id;
end;
$$;
