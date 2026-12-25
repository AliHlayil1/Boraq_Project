-- Creates a company with its first administrator, assistant, bus and driver.
--
-- 1. In Authentication > Users, add two users with "Auto Confirm User" ticked:
--    the administrator and the assistant.
-- 2. Replace the values between the quotes below.
-- 3. Run the whole file in the SQL editor. If anything is wrong, nothing is
--    saved.
do $$
declare
  -- Company
  v_company_name text := 'اسم الشركة';
  v_company_city text := 'دمشق';
  -- Accounts, using the email addresses from step 1
  v_admin_email text := 'admin@example.com';
  v_admin_name text := 'اسم مدير الشركة';
  v_assistant_email text := 'assistant@example.com';
  v_assistant_name text := 'اسم المعاون';
  -- Bus with rows of four seats
  v_bus_name text := 'بولمان';
  v_bus_plate text := '000000';
  v_bus_rows integer := 11;
  -- Driver
  v_driver_name text := 'اسم السائق';
  v_driver_phone text := '0900000000';

  v_company_id uuid;
  v_account record;
begin
  insert into public.companies (name, city)
  values (v_company_name, v_company_city)
  returning id into v_company_id;

  for v_account in
    select * from (values
      (v_admin_email, v_admin_name, 'company_admin'),
      (v_assistant_email, v_assistant_name, 'assistant')
    ) as account (email, full_name, role)
  loop
    update public.profiles
       set full_name = v_account.full_name,
           role = v_account.role,
           company_id = v_company_id
     where role = 'customer'
       and id = (select id from auth.users where email = lower(v_account.email));
    if not found then
      raise exception 'No new user has the email %. Add the user first; one who already has a role is not changed.',
        v_account.email;
    end if;
  end loop;

  insert into public.buses (company_id, name, plate_number, total_seats, seat_layout)
  select v_company_id, v_bus_name, v_bus_plate, v_bus_rows * 4,
         jsonb_build_object(
           'rows', v_bus_rows,
           'columns', 4,
           'seats', jsonb_agg(
             jsonb_build_object(
               'number', ((r - 1) * 4 + c)::text, 'row', r, 'column', c
             ) order by r, c
           )
         )
    from generate_series(1, v_bus_rows) as r, generate_series(1, 4) as c;

  insert into public.drivers (company_id, full_name, phone)
  values (v_company_id, v_driver_name, v_driver_phone);
end;
$$;
