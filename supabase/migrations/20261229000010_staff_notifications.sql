-- Notifications to the company about its customers, decided on 2026-12-26. SRS
-- 13.3 lists events for customers only. Office bookings are the staff's own
-- work, so only bookings that customers make are announced.

-- Tells the active staff with one of these roles in the company of a trip.
create function private.notify_company(
  p_trip_id uuid, p_roles text[], p_title text, p_content text
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, title, content)
  select profile.id, p_title, p_content
    from public.profiles as profile
   where profile.company_id = private.trip_company(p_trip_id)
     and profile.role = any (p_roles)
     and profile.is_active;
$$;

create function private.trip_route(p_trip_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select format('%s – %s', origin_city, destination_city)
    from public.trips where id = p_trip_id;
$$;

create function private.announce_booking()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.notify_company(
    new.trip_id,
    array['company_admin', 'employee'],
    'حجز جديد',
    format('الحجز #BRQ-%s لرحلة %s، عدد المسافرين: %s.',
      new.number, private.trip_route(new.trip_id), new.passengers_count)
  );
  return new;
end;
$$;

create trigger announce_booking
  after insert on public.bookings
  for each row when (new.source = 'customer')
  execute function private.announce_booking();

-- A request that was declined can be made, and is announced, again.
create function private.announce_cancellation_request()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.notify_company(
    new.trip_id,
    array['company_admin', 'employee'],
    'طلب إلغاء حجز',
    format('طلب العميل إلغاء الحجز #BRQ-%s لرحلة %s.',
      new.number, private.trip_route(new.trip_id))
  );
  return new;
end;
$$;

create trigger announce_cancellation_request
  after update of cancellation_requested_at on public.bookings
  for each row when (
    old.cancellation_requested_at is null and new.cancellation_requested_at is not null
  )
  execute function private.announce_cancellation_request();

-- Only the company admin confirms bookings, so only they are told.
create function private.announce_payment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
begin
  select * into v_booking
    from public.bookings
   where id = new.booking_id and source = 'customer' and status = 'pending';
  if found then
    perform private.notify_company(
      v_booking.trip_id,
      array['company_admin'],
      'دفعة بانتظار التأكيد',
      format('دُفع %s ل.س للحجز #BRQ-%s. راجع الحجز لتأكيده أو رفضه.',
        to_char(new.amount, 'FM999,999,999,990'), v_booking.number)
    );
  end if;
  return new;
end;
$$;

create trigger announce_payment
  after update of status on public.payments
  for each row when (old.status <> 'paid' and new.status = 'paid')
  execute function private.announce_payment();

-- The apps are told at once about new notifications. Realtime applies the
-- access rules of the table, so users receive only their own.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
    and not exists (
      select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public' and tablename = 'notifications'
    )
  then
    alter publication supabase_realtime add table public.notifications;
  end if;
end;
$$;
