// SRS 2.2, 2.3, 2.4 and 3.2: employee and assistant accounts.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createStaff } from '../functions/create-staff/create_staff.js';
import { useDatabase } from './support.mjs';

const t = useDatabase();
const update = `select update_staff($1, $2, $3, $4)`;
const profileOf = (id) =>
  t.one(`select full_name, phone, role, company_id, is_active from profiles where id = $1`, [id]);

test('the company admin edits and deactivates staff of their company only', async () => {
  await t.query('adminA', update, [t.ids.employeeA, ' ليلى ', ' ', false]);
  assert.deepEqual(await profileOf(t.ids.employeeA), {
    full_name: 'ليلى', phone: null, role: 'employee', company_id: t.ids.A, is_active: false,
  });
  // A deactivated employee loses access at once.
  assert.deepEqual(await t.query('employeeA', `select id from buses`), []);
  await t.query('adminA', update, [t.ids.employeeA, 'ليلى', '0911', true]);
  assert.equal((await t.query('employeeA', `select id from buses`)).length, 1);

  await t.refuses('adminA', 'name_required', update, [t.ids.employeeA, ' ', null, true]);
  for (const [user, target] of [
    ['adminB', 'employeeA'], ['employeeA', 'assistantA'], ['adminA', 'adminA'],
    ['adminA', 'customer'], ['adminA', 'employeeB'], ['super', 'employeeA'],
  ]) {
    await t.refuses(user, 'not_allowed', update, [t.ids[target], 'x', null, false]);
  }
  await t.refuses(null, 'permission denied', update, [t.ids.employeeA, 'x', null, false]);
});

/** The parts of the secret-key client that the function uses, on the test database. */
function adminClient({ failsToAssign = false } = {}) {
  const asServer = async (text, params) => {
    await t.db.exec('set local role service_role');
    try {
      return await t.sql(text, params);
    } finally {
      await t.db.exec('reset role');
    }
  };
  return {
    auth: {
      // The token is the user's name here.
      getUser: async (token) => ({ data: { user: t.ids[token] ? { id: t.ids[token] } : null } }),
      admin: {
        createUser: async ({ email, user_metadata: metadata }) => {
          if ((await t.sql(`select 1 from auth.users where email = $1`, [email])).length) {
            return { data: { user: null }, error: { code: 'email_exists' } };
          }
          const user = await t.one(
            `insert into auth.users (email, raw_user_meta_data) values ($1, $2) returning id`,
            [email, metadata]);
          return { data: { user }, error: null };
        },
        deleteUser: (id) => t.sql(`delete from auth.users where id = $1`, [id]),
      },
    },
    from: () => ({
      select: () => ({
        eq: (_, id) => ({
          maybeSingle: async () => ({
            data: (await asServer(
              `select p.role, p.is_active, p.company_id,
                 case when c.id is not null then json_build_object('is_active', c.is_active) end
                   as company
               from profiles p left join companies c on c.id = p.company_id where p.id = $1`,
              [id]))[0] ?? null,
          }),
        }),
      }),
      update: (values) => ({
        eq: (_, id) => ({
          select: async () => failsToAssign
            ? { data: null, error: new Error('offline') }
            : {
              data: await asServer(
                `update profiles set role = $2, company_id = $3 where id = $1 returning id`,
                [id, values.role, values.company_id]),
              error: null,
            },
        }),
      }),
    }),
  };
}

const newcomer = {
  full_name: ' سمير ', phone: '0944', email: ' Samir@Example.com ',
  password: 'long enough', role: 'assistant',
};

test('a new account joins the company of the admin who creates it', async () => {
  // A company or role smuggled into the request changes nothing.
  const { status, body } = await createStaff(adminClient(), 'adminA', {
    ...newcomer, company_id: t.ids.B,
  });
  assert.equal(status, 201);
  assert.deepEqual(await profileOf(body.id), {
    full_name: 'سمير', phone: '0944', role: 'assistant', company_id: t.ids.A, is_active: true,
  });
  assert.equal((await t.one(`select email from auth.users where id = $1`, [body.id])).email,
    'samir@example.com');
});

test('only an active company admin creates accounts', async () => {
  const count = async () => (await t.sql(`select id from auth.users`)).length;
  const before = await count();
  for (const user of ['employeeA', 'assistantA', 'customer', 'super']) {
    assert.equal((await createStaff(adminClient(), user, newcomer)).status, 403, user);
  }
  assert.equal((await createStaff(adminClient(), 'nobody', newcomer)).status, 401);
  await t.sql(`update companies set is_active = false where id = $1`, [t.ids.A]);
  assert.equal((await createStaff(adminClient(), 'adminA', newcomer)).status, 403);
  assert.equal(await count(), before);
});

test('unusable details are refused', async () => {
  for (const [change, error] of [
    [{ full_name: ' ' }, 'invalid'],
    [{ email: 'samir' }, 'invalid'],
    [{ role: 'company_admin' }, 'invalid'],
    [{ role: 'super_admin' }, 'invalid'],
    [{ password: 'short' }, 'weak_password'],
    [{ email: 'adminB@example.com'.toLowerCase() }, 'email_taken'],
  ]) {
    if (error === 'email_taken') {
      await t.sql(`update auth.users set email = lower(email)`);
    }
    const answer = await createStaff(adminClient(), 'adminA', { ...newcomer, ...change });
    assert.equal(answer.body.error, error);
  }
  assert.equal((await createStaff(adminClient(), 'adminA', null)).status, 400);
});

test('an account that cannot get its role is removed again', async () => {
  await assert.rejects(createStaff(adminClient({ failsToAssign: true }), 'adminA', newcomer));
  assert.deepEqual(
    await t.sql(`select 1 from auth.users where email = 'samir@example.com'`), []);
});
