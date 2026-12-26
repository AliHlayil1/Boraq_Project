// Creates employee and assistant accounts for the signed-in company admin.
// It needs the secret key, which the platform provides here and which must
// never reach the app. Deploy: npx supabase functions deploy create-staff
import { createClient } from 'npm:@supabase/supabase-js@^2.95.0';
import { corsHeaders } from 'npm:@supabase/supabase-js@^2.95.0/cors';
import { createStaff } from './create_staff.js';

const secretKeys = Deno.env.get('SUPABASE_SECRET_KEYS');
const secretKey = (secretKeys && JSON.parse(secretKeys)['default']) ||
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

const admin = createClient(Deno.env.get('SUPABASE_URL')!, secretKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

Deno.serve(async (request) => {
  const answer = (status: number, body: unknown) =>
    Response.json(body, { status, headers: corsHeaders });

  if (request.method === 'OPTIONS') return answer(200, { ok: true });
  if (request.method !== 'POST') return answer(405, { error: 'invalid' });
  try {
    const token = (request.headers.get('Authorization') ?? '').replace(/^Bearer /i, '');
    const input = await request.json().catch(() => null);
    const { status, body } = await createStaff(admin, token, input);
    return answer(status, body);
  } catch (error) {
    // Never log the request: it holds a password.
    console.error('create-staff failed', error);
    return answer(500, { error: 'unavailable' });
  }
});
