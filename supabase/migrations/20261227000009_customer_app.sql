-- The customer app: the trips a customer has booked, and trip reminders.

-- Adds the plate number, part of the bus information of SRS 7.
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
  ) as reserved_seats,
  bus.plate_number as bus_plate
from public.trips as trip
join public.companies as company on company.id = trip.company_id
join public.buses as bus on bus.id = trip.bus_id
where trip.status = 'scheduled'
  and trip.departure_time > now()
  and company.is_active
  and company.accepts_bookings;

-- The trips the caller has booked, also once they have left, were cancelled or
-- belong to a company that takes no more bookings. Like `public_trips` it runs
-- as its owner, because customers read neither buses nor other passengers.
create view public.booked_trips with (security_barrier) as
select
  trip.id,
  trip.number,
  trip.company_id,
  company.name as company_name,
  company.phone as company_phone,
  bus.name as bus_name,
  bus.plate_number as bus_plate,
  trip.origin_city,
  trip.destination_city,
  trip.departure_time,
  trip.arrival_time,
  trip.price_syp,
  trip.status,
  trip.seat_layout,
  array(
    select passenger.seat_number
      from public.passengers as passenger
     where passenger.trip_id = trip.id and passenger.seat_number is not null
     order by passenger.seat_number
  ) as reserved_seats
from public.trips as trip
join public.companies as company on company.id = trip.company_id
join public.buses as bus on bus.id = trip.bus_id
where private.customer_has_booking_on(trip.id);

revoke all on public.booked_trips from anon, authenticated;
grant select on public.booked_trips to authenticated;

-- Reminders (SRS 13.3), decided on 2026-12-27: 24 and 3 hours before the
-- departure of a confirmed booking.

-- The smallest number of hours already reminded of; null before the first.
alter table public.bookings add column reminded_hours integer;

-- Sends the reminders that are due and returns how many. A booking confirmed
-- late gets only the reminder that still applies.
create function private.send_trip_reminders()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_due record;
  v_count integer := 0;
begin
  for v_due in
    select booking.id, booking.user_id, booking.number,
           trip.origin_city, trip.destination_city,
           trip.departure_time at time zone 'Asia/Damascus' as departs_at,
           reminder.hours
      from public.bookings as booking
      join public.trips as trip on trip.id = booking.trip_id
      cross join lateral (
        select case
          when trip.departure_time <= now() + interval '3 hours' then 3 else 24
        end as hours
      ) as reminder
     where booking.status = 'confirmed'
       and booking.user_id is not null
       and trip.status = 'scheduled'
       and trip.departure_time > now()
       and trip.departure_time <= now() + interval '24 hours'
       and (booking.reminded_hours is null or booking.reminded_hours > reminder.hours)
     order by booking.id
       for update of booking skip locked
  loop
    update public.bookings set reminded_hours = v_due.hours where id = v_due.id;
    perform private.notify(
      v_due.user_id,
      case v_due.hours when 3 then 'رحلتك بعد قليل' else 'تذكير برحلتك القادمة' end,
      format('رحلة %s – %s تنطلق %s الساعة %s. رقم حجزك %s.',
        v_due.origin_city, v_due.destination_city,
        to_char(v_due.departs_at, 'YYYY/MM/DD'), to_char(v_due.departs_at, 'HH24:MI'),
        v_due.number)
    );
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

-- No application calls it.
revoke execute on function private.send_trip_reminders() from public, anon, authenticated;

-- A trip that is moved is announced again at its new time.
create function private.reset_trip_reminders()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.bookings
     set reminded_hours = null
   where trip_id = new.id and reminded_hours is not null;
  return new;
end;
$$;

create trigger reset_trip_reminders
  after update of departure_time on public.trips
  for each row when (old.departure_time is distinct from new.departure_time)
  execute function private.reset_trip_reminders();

-- Supabase has pg_cron; the local test database does not.
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron with schema pg_catalog;
    perform cron.schedule(
      'trip-reminders', '*/15 * * * *', 'select private.send_trip_reminders()'
    );
  end if;
end;
$$;
