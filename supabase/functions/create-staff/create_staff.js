// The rules for creating a staff account, apart from the server around them so
// that supabase/tests can run them.

const refuse = (status, error) => ({ status, body: { error } });
const text = (value) => (typeof value === 'string' ? value.trim() : '');

/**
 * Creates an employee or assistant in the caller's own company.
 *
 * `admin` is a Supabase client with the secret key, which ignores the access
 * rules, so everything about the caller is checked here. The company always
 * comes from the caller's profile, never from the request.
 */
export async function createStaff(admin, token, input) {
  const { data: caller } = await admin.auth.getUser(token);
  if (!caller?.user) return refuse(401, 'not_allowed');

  const { data: profile, error: profileError } = await admin
    .from('profiles')
    .select('role,is_active,company_id,company:companies(is_active)')
    .eq('id', caller.user.id)
    .maybeSingle();
  if (profileError) throw profileError;
  if (
    profile?.role !== 'company_admin' || !profile.is_active || !profile.company?.is_active
  ) {
    return refuse(403, 'not_allowed');
  }

  const fullName = text(input?.full_name);
  const phone = text(input?.phone) || null;
  const email = text(input?.email).toLowerCase();
  const password = typeof input?.password === 'string' ? input.password : '';
  if (!fullName || !email.includes('@') || !['employee', 'assistant'].includes(input?.role)) {
    return refuse(400, 'invalid');
  }
  if (password.length < 8) return refuse(400, 'weak_password');

  const { data: created, error } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { full_name: fullName, phone },
  });
  if (error) {
    if (error.code === 'email_exists') return refuse(409, 'email_taken');
    if (error.code === 'weak_password') return refuse(400, 'weak_password');
    if (error.code === 'email_address_invalid' || error.code === 'validation_failed') {
      return refuse(400, 'invalid');
    }
    throw error;
  }

  // The database has just made this account a customer; give it its real role.
  const { data: updated, error: roleError } = await admin
    .from('profiles')
    .update({ role: input.role, company_id: profile.company_id })
    .eq('id', created.user.id)
    .select('id');
  if (roleError || updated.length !== 1) {
    // Without its role the account would be a stray customer.
    await admin.auth.admin.deleteUser(created.user.id);
    throw roleError ?? new Error('The new account has no profile');
  }
  return { status: 201, body: { id: created.user.id } };
}
