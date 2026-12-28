-- Business operations. Errors carry a short code, such as `seat_taken`, for
-- the applications to translate.

-- Accounts ------------------------------------------------------------------

-- Every sign-up becomes a customer. Staff roles are assigned afterwards by a
-- trusted server using the service role.
create function private.create_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''), new.email, ''),
    new.raw_user_meta_data ->> 'phone'
  );
  return new;
end;
$$;

create trigger create_profile
  after insert on auth.users
  for each row execute function private.create_profile();

create function public.set_account_active(p_user_id uuid, p_is_active boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles
     set is_active = p_is_active
   where id = p_user_id
     and (
       (role = 'company_admin' and private.caller_role() = 'super_admin')
       or (
         role in ('employee', 'assistant')
         and company_id = private.company_as('company_admin')
       )
     );
  if not found then
    raise exception 'not_allowed';
  end if;
end;
$$;

-- Buses and trips -----------------------------------------------------------

create function private.check_trip()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    select seat_layout into new.seat_layout
      from public.buses
     where id = new.bus_id and company_id = new.company_id and is_active;
    if not found then
      raise exception 'bus_unavailable';
    end if;
    if not exists (
      select 1 from public.drivers
       where id = new.driver_id and company_id = new.company_id and is_active
    ) then
      raise exception 'driver_unavailable';
    end if;
  elsif new.status = old.status and old.status <> 'scheduled' then
    raise exception 'trip_not_scheduled';
  elsif (new.origin_city, new.destination_city)
      is distinct from (old.origin_city, old.destination_city)
    and exists (
      select 1 from public.bookings
       where trip_id = new.id and status in ('pending', 'confirmed')
    )
  then
    raise exception 'trip_has_bookings';
  end if;

  if new.assistant_id is not null
    and (tg_op = 'INSERT' or new.assistant_id <> old.assistant_id)
    and not exists (
      select 1 from public.profiles
       where id = new.assistant_id
         and company_id = new.company_id
         and role = 'assistant'
         and is_active
    )
  then
    raise exception 'assistant_unavailable';
  end if;

  if (tg_op = 'INSERT' or new.departure_time <> old.departure_time)
    and new.departure_time <= now()
  then
    raise exception 'departure_in_past';
  end if;
  return new;
end;
$$;

create trigger check_trip
  before insert or update on public.trips
  for each row execute function private.check_trip();

-- Gives a changed layout to upcoming trips that have no seats sold yet.
create function private.share_seat_layout()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Wait for bookings in progress before looking for sold seats.
  perform 1 from public.trips
    where bus_id = new.id and status = 'scheduled'
    order by id
    for update;
  update public.trips as trip
     set seat_layout = new.seat_layout
   where trip.bus_id = new.id
     and trip.status = 'scheduled'
     and not exists (
       select 1 from public.passengers
        where trip_id = trip.id and seat_number is not null
     );
  return null;
end;
$$;

create trigger share_seat_layout
  after update of seat_layout on public.buses
  for each row
  when (new.seat_layout is distinct from old.seat_layout)
  execute function private.share_seat_layout();

create function private.save_rest_stops(p_trip_id uuid, p_rest_stops jsonb)
returns void
language sql
set search_path = ''
as $$
  delete from public.trip_rest_stops where trip_id = p_trip_id;
  insert into public.trip_rest_stops (trip_id, position, name, duration_minutes)
  select p_trip_id, position, btrim(stop ->> 'name'), (stop ->> 'duration_minutes')::integer
    from jsonb_array_elements(p_rest_stops) with ordinality as entry (stop, position);
$$;

-- Both trip functions run with the caller's own rights, so the policies apply.
create function public.create_trip(
  p_bus_id uuid,
  p_driver_id uuid,
  p_assistant_id uuid,
  p_origin_city text,
  p_destination_city text,
  p_departure_time timestamptz,
  p_arrival_time timestamptz,
  p_price_syp numeric,
  p_rest_stops jsonb default '[]'
)
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  v_company_id uuid := private.company_as('company_admin');
  v_trip_id uuid;
begin
  if v_company_id is null then
    raise exception 'not_allowed';
  end if;
  insert into public.trips (
    company_id, bus_id, driver_id, assistant_id, origin_city, destination_city,
    departure_time, arrival_time, price_syp
  )
  values (
    v_company_id, p_bus_id, p_driver_id, p_assistant_id, btrim(p_origin_city),
    btrim(p_destination_city), p_departure_time, p_arrival_time, p_price_syp
  )
  returning id into v_trip_id;
  perform private.save_rest_stops(v_trip_id, p_rest_stops);
  return v_trip_id;
end;
$$;

create function public.update_trip(
  p_trip_id uuid,
  p_assistant_id uuid,
  p_origin_city text,
  p_destination_city text,
  p_departure_time timestamptz,
  p_arrival_time timestamptz,
  p_price_syp numeric,
  p_rest_stops jsonb
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  update public.trips
     set assistant_id = p_assistant_id,
         origin_city = btrim(p_origin_city),
         destination_city = btrim(p_destination_city),
         departure_time = p_departure_time,
         arrival_time = p_arrival_time,
         price_syp = p_price_syp
   where id = p_trip_id;
  if not found then
    raise exception 'trip_not_found';
  end if;
  perform private.save_rest_stops(p_trip_id, p_rest_stops);
end;
$$;

create function private.notify(p_user_id uuid, p_title text, p_content text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, title, content)
  select p_user_id, p_title, p_content where p_user_id is not null;
$$;

create function public.cancel_trip(p_trip_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_trip public.trips;
begin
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
  perform private.notify(
    customer.user_id,
    'تم إلغاء الرحلة',
    format('أُلغيت رحلة %s – %s، ولم تعد تذكرتك صالحة.',
      v_trip.origin_city, v_trip.destination_city)
  )
  from (
    select distinct user_id
      from public.bookings
     where trip_id = p_trip_id and status in ('pending', 'confirmed')
  ) as customer;
end;
$$;

create function public.start_trip(p_trip_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
begin
  select status into v_status
    from public.trips
   where id = p_trip_id
     and assistant_id = auth.uid()
     and private.caller_role() = 'assistant'
     for update;
  if not found then
    raise exception 'not_allowed';
  end if;
  if v_status <> 'scheduled' then
    raise exception 'trip_not_scheduled';
  end if;
  update public.trips set status = 'ongoing', started_at = now() where id = p_trip_id;
end;
$$;

create function public.end_trip(p_trip_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
begin
  select status into v_status
    from public.trips
   where id = p_trip_id
     and assistant_id = auth.uid()
     and private.caller_role() = 'assistant'
     for update;
  if not found then
    raise exception 'not_allowed';
  end if;
  if v_status <> 'ongoing' then
    raise exception 'trip_not_ongoing';
  end if;
  update public.trips set status = 'completed', ended_at = now() where id = p_trip_id;
end;
$$;

-- Bookings ------------------------------------------------------------------

create function private.layout_has_seat(p_layout jsonb, p_seat text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select exists (
    select 1 from jsonb_array_elements(p_layout -> 'seats') as seat
     where seat ->> 'number' = p_seat
  );
$$;

-- `p_passengers` is an array of {full_name, phone, national_id, seat_number};
-- a missing seat number asks for automatic allocation.
create function public.create_booking(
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

-- Marks a pending booking confirmed and tells its customer.
create function private.confirm(p_booking public.bookings)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.bookings set status = 'confirmed' where id = p_booking.id;
  perform private.notify(
    p_booking.user_id,
    'تم تأكيد الحجز',
    format('تم تأكيد حجزك رقم %s.', p_booking.number)
  );
end;
$$;

-- Ends a booking and frees its seats; the passengers stay on record.
create function private.release_seats(p_booking_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.passengers set seat_number = null where booking_id = p_booking_id;
$$;

-- The caller's own company booking, locked, for the company admin.
create function private.lock_company_booking(p_booking_id uuid)
returns public.bookings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
begin
  select * into v_booking
    from public.bookings
   where id = p_booking_id
     and private.trip_company(trip_id) = private.company_as('company_admin')
     for update;
  if not found then
    raise exception 'booking_not_found';
  end if;
  return v_booking;
end;
$$;

-- The caller's own booking, locked, for the customer.
create function private.lock_customer_booking(p_booking_id uuid)
returns public.bookings
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
begin
  select * into v_booking
    from public.bookings
   where id = p_booking_id
     and user_id = auth.uid()
     and private.caller_role() = 'customer'
     for update;
  if not found then
    raise exception 'booking_not_found';
  end if;
  return v_booking;
end;
$$;

-- Fails unless the trip is still waiting to depart; keeps it so until commit.
create function private.require_scheduled_trip(p_trip_id uuid)
returns public.trips
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_trip public.trips;
begin
  select * into v_trip
    from public.trips
   where id = p_trip_id and status = 'scheduled'
     for update;
  if not found then
    raise exception 'trip_unavailable';
  end if;
  return v_trip;
end;
$$;

-- The mock payment provider: the caller decides whether the payment succeeds.
-- Replace this function, and the refund in reject_booking, to go live.
create function public.pay_booking(p_booking_id uuid, p_succeeds boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_payment public.payments;
begin
  select * into v_booking
    from public.bookings
   where id = p_booking_id
     and (
       (source = 'customer' and user_id = auth.uid() and private.caller_role() = 'customer')
       or (
         source = 'office'
         and private.trip_company(trip_id) = private.company_as('company_admin', 'employee')
       )
     )
     for update;
  if not found then
    raise exception 'booking_not_found';
  end if;
  if v_booking.status <> 'pending' then
    raise exception 'booking_not_pending';
  end if;
  perform private.require_scheduled_trip(v_booking.trip_id);

  select * into v_payment
    from public.payments
   where booking_id = p_booking_id and status <> 'failed';
  if v_payment.status = 'paid' then
    raise exception 'already_paid';
  end if;
  if v_payment.id is null then
    insert into public.payments (booking_id, method, amount)
    values (p_booking_id, 'electronic', v_booking.total_amount)
    returning * into v_payment;
  end if;

  update public.payments
     set status = case when p_succeeds then 'paid' else 'failed' end,
         updated_at = clock_timestamp()
   where id = v_payment.id;
  if p_succeeds and v_booking.source = 'office' then
    perform private.confirm(v_booking);
  end if;
end;
$$;

create function public.confirm_booking(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings := private.lock_company_booking(p_booking_id);
begin
  if v_booking.status <> 'pending' then
    raise exception 'booking_not_pending';
  end if;
  if not exists (
    select 1 from public.payments where booking_id = p_booking_id and status = 'paid'
  ) then
    raise exception 'booking_not_paid';
  end if;
  perform private.require_scheduled_trip(v_booking.trip_id);
  perform private.confirm(v_booking);
end;
$$;

create function public.reject_booking(p_booking_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings := private.lock_company_booking(p_booking_id);
  v_reason text := btrim(p_reason);
begin
  if v_booking.status <> 'pending' then
    raise exception 'booking_not_pending';
  end if;
  if coalesce(v_reason, '') = '' then
    raise exception 'reason_required';
  end if;
  update public.bookings
     set status = 'rejected', rejection_reason = v_reason
   where id = p_booking_id;
  perform private.release_seats(p_booking_id);
  update public.payments
     set status = case status when 'paid' then 'refunded' else 'failed' end,
         updated_at = clock_timestamp()
   where booking_id = p_booking_id and status in ('paid', 'pending');
  perform private.notify(
    v_booking.user_id,
    'تم رفض الحجز',
    format('رُفض حجزك رقم %s. السبب: %s', v_booking.number, v_reason)
  );
end;
$$;

create function public.request_booking_cancellation(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings := private.lock_customer_booking(p_booking_id);
begin
  if v_booking.status not in ('pending', 'confirmed') then
    raise exception 'booking_closed';
  end if;
  perform private.require_scheduled_trip(v_booking.trip_id);
  update public.bookings
     set cancellation_requested_at = coalesce(cancellation_requested_at, now())
   where id = p_booking_id;
end;
$$;

-- Approves or declines a customer's cancellation request.
create function public.resolve_booking_cancellation(p_booking_id uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings := private.lock_company_booking(p_booking_id);
begin
  if v_booking.cancellation_requested_at is null
    or v_booking.status not in ('pending', 'confirmed')
  then
    raise exception 'no_cancellation_request';
  end if;
  if not coalesce(p_approve, false) then
    update public.bookings set cancellation_requested_at = null where id = p_booking_id;
    return;
  end if;
  -- Only a rejection refunds, so a paid booking under review must take it.
  if v_booking.status = 'pending' and exists (
    select 1 from public.payments where booking_id = p_booking_id and status = 'paid'
  ) then
    raise exception 'reject_to_refund';
  end if;
  update public.bookings set status = 'cancelled' where id = p_booking_id;
  perform private.release_seats(p_booking_id);
  update public.payments
     set status = 'failed', updated_at = clock_timestamp()
   where booking_id = p_booking_id and status = 'pending';
end;
$$;

create function public.change_seat(p_passenger_id uuid, p_seat_number text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_trip public.trips;
begin
  v_booking := private.lock_customer_booking(
    (select booking_id from public.passengers where id = p_passenger_id)
  );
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

-- Boarding ------------------------------------------------------------------

create function public.scan_booking(p_qr_token uuid)
returns table (
  booking_id uuid,
  passenger_id uuid,
  full_name text,
  seat_number text,
  is_boarded boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  return query
    select booking.id, passenger.id, passenger.full_name, passenger.seat_number,
           passenger.is_boarded
      from public.bookings as booking
      join public.trips as trip on trip.id = booking.trip_id
      join public.passengers as passenger on passenger.booking_id = booking.id
     where booking.qr_token = p_qr_token
       and trip.status in ('scheduled', 'ongoing')
       and private.assists_booking(booking.id)
     order by passenger.seat_number;
  if not found then
    raise exception 'ticket_invalid';
  end if;
end;
$$;

create function public.board_passenger(p_passenger_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_is_boarded boolean;
begin
  select passenger.is_boarded into v_is_boarded
    from public.passengers as passenger
    join public.trips as trip on trip.id = passenger.trip_id
   where passenger.id = p_passenger_id
     and trip.status in ('scheduled', 'ongoing')
     and private.assists_booking(passenger.booking_id)
     for update of passenger;
  if not found then
    raise exception 'ticket_invalid';
  end if;
  if v_is_boarded then
    raise exception 'already_boarded';
  end if;
  update public.passengers set is_boarded = true where id = p_passenger_id;
end;
$$;

-- The API roles call only these.
grant execute on function
  public.set_account_active,
  public.create_trip,
  public.update_trip,
  public.cancel_trip,
  public.start_trip,
  public.end_trip,
  public.create_booking,
  public.pay_booking,
  public.confirm_booking,
  public.reject_booking,
  public.request_booking_cancellation,
  public.resolve_booking_cancellation,
  public.change_seat,
  public.scan_booking,
  public.board_passenger
to authenticated;

-- create_trip and update_trip run as the caller and need this helper.
grant execute on function private.save_rest_stops to authenticated;
