-- What the assistant app needs beyond the existing rules. Assistants cannot
-- read drivers, because a policy would show them every column. This view shows
-- only how to reach the driver of each trip assigned to the caller. It runs as
-- its owner on purpose.
create view public.assigned_trip_drivers with (security_barrier) as
select trip.id as trip_id, driver.full_name, driver.phone
  from public.trips as trip
  join public.drivers as driver on driver.id = trip.driver_id
 where trip.assistant_id = (select auth.uid())
   and (select private.caller_role()) = 'assistant';

revoke all on public.assigned_trip_drivers from anon, authenticated;
grant select on public.assigned_trip_drivers to authenticated;
