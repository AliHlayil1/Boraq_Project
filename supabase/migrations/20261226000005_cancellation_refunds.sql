-- Decided on 2026-12-26: cancelling a trip closes its bookings and refunds the
-- paid ones in full through the mock provider.
create or replace function public.cancel_trip(p_trip_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_trip public.trips;
begin
  -- Reviews and payments lock the booking and then its trip. Taking the locks
  -- in the same order keeps a cancellation from deadlocking with them.
  perform 1
    from public.bookings as booking
    join public.trips as trip on trip.id = booking.trip_id
   where booking.trip_id = p_trip_id
     and trip.company_id = private.company_as('company_admin')
   order by booking.id
     for update of booking;
  select * into v_trip
    from public.trips
   where id = p_trip_id and company_id = private.company_as('company_admin')
     for update;
  if not found then
    raise exception 'not_allowed';
  end if;
  if v_trip.status <> 'scheduled' then
    raise exception 'trip_not_scheduled';
  end if;
  update public.trips set status = 'cancelled' where id = p_trip_id;

  -- One notice per customer, who may hold several bookings.
  perform private.notify(
    customer.user_id,
    'تم إلغاء الرحلة',
    format('أُلغيت رحلة %s – %s، ولم تعد تذكرتك صالحة.%s',
      v_trip.origin_city, v_trip.destination_city,
      case when customer.has_paid then ' سيُعاد إليك المبلغ المدفوع كاملاً.' else '' end)
  )
  from (
    select booking.user_id,
           bool_or(exists (
             select 1 from public.payments
              where booking_id = booking.id and status = 'paid'
           )) as has_paid
      from public.bookings as booking
     where booking.trip_id = p_trip_id and booking.status in ('pending', 'confirmed')
     group by booking.user_id
  ) as customer;

  update public.payments
     set status = case status when 'paid' then 'refunded' else 'failed' end,
         updated_at = clock_timestamp()
   where status in ('paid', 'pending')
     and booking_id in (
       select id from public.bookings
        where trip_id = p_trip_id and status in ('pending', 'confirmed')
     );
  update public.passengers
     set seat_number = null
   where booking_id in (
     select id from public.bookings
      where trip_id = p_trip_id and status in ('pending', 'confirmed')
   );
  update public.bookings
     set status = 'cancelled'
   where trip_id = p_trip_id and status in ('pending', 'confirmed');
end;
$$;

-- Customers change the seats of their own bookings. Office staff do it for
-- the bookings they made on a customer's behalf.
create or replace function public.change_seat(p_passenger_id uuid, p_seat_number text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_trip public.trips;
begin
  select * into v_booking
    from public.bookings
   where id = (select booking_id from public.passengers where id = p_passenger_id)
     and (
       (user_id = auth.uid() and private.caller_role() = 'customer')
       or (
         source = 'office'
         and private.trip_company(trip_id) = private.company_as('company_admin', 'employee')
       )
     )
     for update;
  if not found then
    raise exception 'booking_not_found';
  end if;
  if v_booking.status not in ('pending', 'confirmed') then
    raise exception 'booking_closed';
  end if;
  v_trip := private.require_scheduled_trip(v_booking.trip_id);
  if v_trip.departure_time <= now() then
    raise exception 'trip_unavailable';
  end if;
  if not private.layout_has_seat(v_trip.seat_layout, p_seat_number) then
    raise exception 'seat_unknown';
  end if;
  if exists (
    select 1 from public.passengers
     where trip_id = v_trip.id and seat_number = p_seat_number and id <> p_passenger_id
  ) then
    raise exception 'seat_taken';
  end if;
  update public.passengers
     set seat_number = p_seat_number
   where id = p_passenger_id and not is_boarded;
  if not found then
    raise exception 'already_boarded';
  end if;
end;
$$;
