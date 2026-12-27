// The rules for creating a company admin, apart from the server around them so
// that supabase/tests can run them.

const refuse = (status, error) => ({ status, body: { error } });
const text = (value) => (typeof value === 'string' ? value.trim() : '');
const uuid = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

/**
 * Creates an admin for the company `input.company_id`, or for the new company
 * described by `input.company`. Either everything is created or nothing is.
 *
 * `admin` is a Supabase client with the secret key, which ignores the access
 * rules, so everything about the caller is checked here.
 */
export async function createCompanyAdmin(admin, token, input) {
  const { data: caller } = await admin.auth.getUser(token);
  if (!caller?.user) return refuse(401, 'not_allowed');

  const { data: profile, error: profileError } = await admin
    .from('profiles')
    .select('role,is_active')
    .eq('id', caller.user.id)
    .maybeSingle();
  if (profileError) throw profileError;
  if (profile?.role !== 'super_admin' || !profile.is_active) {
    return refuse(403, 'not_allowed');
  }

  const fullName = text(input?.full_name);
  const phone = text(input?.phone) || null;
  const email = text(input?.email).toLowerCase();
  const password = typeof input?.password === 'string' ? input.password : '';
  if (!fullName || !email.includes('@')) return refuse(400, 'invalid');
  if (password.length < 8) return refuse(400, 'weak_password');

  let companyId = null;
  let newCompany = null;
  if (input.company) {
    newCompany = {
      name: text(input.company.name),
      city: text(input.company.city) || null,
      phone: text(input.company.phone) || null,
    };
    if (!newCompany.name) return refuse(400, 'invalid');
  } else {
    if (!uuid.test(text(input.company_id))) return refuse(400, 'invalid');
    const { data: company, error } = await admin
      .from('companies')
      .select('id')
      .eq('id', text(input.company_id))
      .maybeSingle();
    if (error) throw error;
    if (!company) return refuse(400, 'invalid');
    companyId = company.id;
  }

  // The account comes first, because a taken email is the likeliest refusal.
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

  try {
    if (newCompany) {
      const { data: company, error: companyError } = await admin
        .from('companies')
        .insert(newCompany)
        .select('id')
        .single();
      if (companyError) throw companyError;
      companyId = company.id;
    }
    // The database has just made this account a customer; give it its role.
    const { data: updated, error: roleError } = await admin
      .from('profiles')
      .update({ role: 'company_admin', company_id: companyId })
      .eq('id', created.user.id)
      .select('id');
    if (roleError) throw roleError;
    if (updated.length !== 1) throw new Error('The new account has no profile');
  } catch (failure) {
    // Leave neither a stray customer nor a company without an admin.
    await admin.auth.admin.deleteUser(created.user.id);
    if (newCompany && companyId) {
      await admin.from('companies').delete().eq('id', companyId);
    }
    throw failure;
  }
  return { status: 201, body: { id: created.user.id, company_id: companyId } };
}
