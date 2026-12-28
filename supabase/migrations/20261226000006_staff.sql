-- The company admin corrects the details of employees and assistants, and
-- activates or deactivates them. Nobody changes a role or company this way.
create function public.update_staff(
  p_user_id uuid,
  p_full_name text,
  p_phone text,
  p_is_active boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(btrim(p_full_name), '') = '' then
    raise exception 'name_required';
  end if;
  update public.profiles
     set full_name = btrim(p_full_name),
         phone = nullif(btrim(p_phone), ''),
         is_active = p_is_active
   where id = p_user_id
     and role in ('employee', 'assistant')
     and company_id = private.company_as('company_admin');
  if not found then
    raise exception 'not_allowed';
  end if;
end;
$$;

grant execute on function public.update_staff to authenticated;
