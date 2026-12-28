// SRS 2.1, 3.1 and 3.2: companies and their admins, managed by the Super Admin.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createCompanyAdmin } from '../functions/create-company-admin/create_company_admin.js';
import {
  book, bookSql, confirmedBooking, passenger, pay, useDatabase,
} from './support.mjs';

const t = useDatabase();
const deactivate = `select deactivate_company($1) as done`;
const activate = `select activate_company($1)`;
const others = ['adminA', 'employeeA', 'assistantA', 'customer'];

const overview = async () =>
  (await t.query('super', `select platform_overview() as it`))[0].it;
const companyA = async () =>
  (await overview()).companies.find((company) => company.id === t.ids.A);
const stateOfA = () =>
  t.one(`select is_active, accepts_bookings from companies where id = $1`, [t.ids.A]);
const stop = async () => (await t.query('super', deactivate, [t.ids.A]))[0].done;

test('a company with nothing to finish is deactivated at once', async () => {
  // Its scheduled trip has no bookings.
  assert.equal(await stop(), true);
  assert.deepEqual(await stateOfA(), { is_active: false, accepts_bookings: false });
  assert.deepEqual(await t.query('adminA', `select id from trips`), []);

  await t.query('super', activate, [t.ids.A]);
  assert.deepEqual(await stateOfA(), { is_active: true, accepts_bookings: true });
  assert.equal((await t.query('adminA', `select id from trips`)).length, 1);
  await book(t, 'adminA', ['1'], { method: 'cash' });
});

test('booked trips keep the company working, without new bookings', async () => {
  const confirmed = await confirmedBooking(t, ['1']);
  const pending = await book(t, 'customer2', ['2']);
  assert.equal(await stop(), false);
  assert.deepEqual(await stateOfA(), { is_active: true, accepts_bookings: false });

  // Nobody books any more, and visitors are not offered its trips.
  for (const [user, method] of [
    ['adminA', 'cash'], ['employeeA', 'cash'], ['customer', 'electronic'],
  ]) {
    await t.refuses(user, 'bookings_stopped', bookSql,
      [t.ids.tripA, JSON.stringify([passenger()]), method]);
  }
  assert.deepEqual(await t.query(null, `select distinct company_id from public_trips`),
    [{ company_id: t.ids.B }]);
  assert.deepEqual(
    await t.query(null, `select id from trip_rest_stops where trip_id = $1`, [t.ids.tripA]), []);
  // The other company is untouched.
  await book(t, 'adminB', ['1'], { trip: 'tripB', method: 'cash' });

  // What was booked goes on: paying, reviewing and changing seats.
  await pay(t, 'customer2', pending);
  await t.query('adminA', `select confirm_booking($1)`, [pending]);
  const { id } = await t.one(`select id from passengers where booking_id = $1`, [confirmed]);
  await t.query('customer', `select change_seat($1, '5')`, [id]);
  assert.equal((await t.query('customer', `select id from trips`)).length, 1);

  // An ongoing trip still blocks; a completed one does not.
  await t.sql(`update trips set departure_time = now() + interval '1 minute' where id = $1`,
    [t.ids.tripA]);
  await t.query('assistantA', `select start_trip($1)`, [t.ids.tripA]);
  assert.equal(await stop(), false);
  await t.query('assistantA', `select end_trip($1)`, [t.ids.tripA]);
  assert.equal(await stop(), true);
  assert.deepEqual(await stateOfA(), { is_active: false, accepts_bookings: false });
});

test('cancelling the booked trips also clears the way', async () => {
  await book(t, 'customer', ['1']);
  assert.equal(await stop(), false);
  await t.query('adminA', `select cancel_trip($1)`, [t.ids.tripA]);
  assert.equal(await stop(), true);
});

test('bookings open again when a stopped company is reactivated', async () => {
  await book(t, 'customer', ['1']);
  await stop();
  await t.query('super', activate, [t.ids.A]);
  await book(t, 'customer2', ['2']);
});

test('only the Super Admin changes a company, and its status only through the functions',
  async () => {
    for (const user of others) {
      await t.refuses(user, 'not_allowed', deactivate, [t.ids.A]);
      await t.refuses(user, 'not_allowed', activate, [t.ids.A]);
      await t.refuses(user, 'not_allowed', `select platform_overview()`);
      assert.deepEqual(
        await t.query(user, `update companies set name = 'X' where id = $1 returning id`,
          [t.ids.A]), [], user);
    }
    await t.refuses(null, 'permission denied', deactivate, [t.ids.A]);
    await t.refuses(null, 'permission denied', activate, [t.ids.A]);
    await t.refuses(null, 'permission denied', `select platform_overview()`);
    for (const column of ['is_active', 'accepts_bookings']) {
      await t.refuses('super', 'permission denied', `update companies set ${column} = false`);
    }
    await t.refuses('super', 'company_not_found', deactivate, [t.ids.adminA]);
    await t.refuses('super', 'company_not_found', activate, [t.ids.adminA]);

    await t.query('super', `update companies set name = 'X', city = 'حمص' where id = $1`,
      [t.ids.A]);
    assert.equal((await companyA()).name, 'X');
  });

test('a deactivated Super Admin has no access', async () => {
  await t.sql(`update profiles set is_active = false where id = $1`, [t.ids.super]);
  await t.refuses('super', 'not_allowed', `select platform_overview()`);
  await t.refuses('super', 'not_allowed', deactivate, [t.ids.A]);
});

test('the overview counts each company', async () => {
  await confirmedBooking(t, ['1', '2']);
  const rejected = await book(t, 'customer2', ['3']);
  await t.query('adminA', `select reject_booking($1, 'x')`, [rejected]);
  const old = await book(t, 'customer2', ['4']);
  await t.sql(`update bookings set created_at = now() - interval '40 days' where id = $1`, [old]);
  // Now in Syria, whatever the server's time zone.
  await t.sql(`set local session_replication_role = replica`);
  await t.sql(`insert into trips (company_id, bus_id, driver_id, assistant_id, origin_city,
      destination_city, departure_time, arrival_time, price_syp, seat_layout, status)
    select company_id, bus_id, driver_id, assistant_id, 'a', 'b',
      (date_trunc('day', now() at time zone 'Asia/Damascus') + extra.at)
        at time zone 'Asia/Damascus',
      now() + interval '3 days', 1, seat_layout, extra.status
    from trips cross join (values
      (interval '1 minute', 'ongoing'), (interval '1439 minutes', 'completed'),
      (interval '12 hours', 'cancelled'), (interval '-1 minute', 'completed')
    ) as extra (at, status)
    where trips.id = $1`, [t.ids.tripA]);
  await t.sql(`set local session_replication_role = origin`);

  const { created_at: createdAt, ...company } = await companyA();
  assert.ok(Date.parse(createdAt));
  assert.deepEqual(company, {
    id: t.ids.A, name: 'Company A', city: null, phone: null,
    is_active: true, accepts_bookings: true,
    employees: 1, assistants: 2, drivers: 1, buses: 1,
    trips_today: 2, bookings_this_month: 1,
    ongoing_trips: 1, booked_trips: 1, open_bookings: 2,
  });
});

test('the overview names company admins and nobody else', async () => {
  const it = await overview();
  assert.deepEqual(it.admins.find((admin) => admin.company_id === t.ids.A), {
    id: t.ids.adminA, company_id: t.ids.A, full_name: 'adminA', phone: null,
    email: 'adminA@example.com', is_active: true,
  });
  assert.equal(it.admins.length, 2);
  assert.doesNotMatch(JSON.stringify(it), /employeeA|assistantA|customer|Driver/);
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
  const ok = (data) => ({ data, error: null });
  return {
    auth: {
      // The token is the user's name here.
      getUser: async (token) => ({ data: { user: t.ids[token] ? { id: t.ids[token] } : null } }),
      admin: {
        createUser: async ({ email, user_metadata: metadata }) => {
          if ((await t.sql(`select 1 from auth.users where lower(email) = $1`, [email])).length) {
            return { data: { user: null }, error: { code: 'email_exists' } };
          }
          const user = await t.one(
            `insert into auth.users (email, raw_user_meta_data) values ($1, $2) returning id`,
            [email, metadata]);
          return ok({ user });
        },
        deleteUser: (id) => t.sql(`delete from auth.users where id = $1`, [id]),
      },
    },
    from: (table) => ({
      select: (columns) => ({
        eq: (_, id) => ({
          maybeSingle: async () =>
            ok((await asServer(`select ${columns} from ${table} where id = $1`, [id]))[0] ?? null),
        }),
      }),
      insert: ({ name, city, phone }) => ({
        select: () => ({
          single: async () => ok((await asServer(
            `insert into companies (name, city, phone) values ($1, $2, $3) returning id`,
            [name, city, phone]))[0]),
        }),
      }),
      update: (values) => ({
        eq: (_, id) => ({
          select: async () => failsToAssign
            ? { data: null, error: new Error('offline') }
            : ok(await asServer(
              `update profiles set role = $2, company_id = $3 where id = $1 returning id`,
              [id, values.role, values.company_id])),
        }),
      }),
      delete: () => ({
        eq: (_, id) => asServer(`delete from ${table} where id = $1`, [id]),
      }),
    }),
  };
}

const newcomer = {
  full_name: ' سامر ', phone: ' ', email: ' Samer@Example.com ', password: 'long enough',
};
const newCompany = { name: ' شركة قاسيون ', city: 'دمشق', phone: '' };
const counts = async () => ({
  users: (await t.sql(`select id from auth.users`)).length,
  companies: (await t.sql(`select id from companies`)).length,
});

test('a company is created together with its first admin', async () => {
  const { status, body } = await createCompanyAdmin(adminClient(), 'super', {
    ...newcomer, company: newCompany,
  });
  assert.equal(status, 201);
  assert.deepEqual(
    await t.one(`select name, city, phone, is_active, accepts_bookings from companies
      where id = $1`, [body.company_id]),
    { name: 'شركة قاسيون', city: 'دمشق', phone: null, is_active: true, accepts_bookings: true });
  assert.deepEqual(
    await t.one(`select full_name, phone, role, company_id, is_active from profiles
      where id = $1`, [body.id]),
    { full_name: 'سامر', phone: null, role: 'company_admin', company_id: body.company_id,
      is_active: true });
  // The new admin works in that company.
  t.ids.samer = body.id;
  assert.equal((await t.query('samer', `insert into drivers (company_id, full_name, phone)
    values ($1, 'x', '1') returning id`, [body.company_id])).length, 1);
});

test('an existing company gets another admin', async () => {
  const { status, body } = await createCompanyAdmin(adminClient(), 'super', {
    ...newcomer, company_id: t.ids.B, role: 'super_admin',
  });
  assert.equal(status, 201);
  assert.deepEqual(await t.one(`select role, company_id from profiles where id = $1`, [body.id]),
    { role: 'company_admin', company_id: t.ids.B });
});

test('only the Super Admin creates company admins', async () => {
  const before = await counts();
  const input = { ...newcomer, company: newCompany };
  for (const user of others) {
    assert.equal((await createCompanyAdmin(adminClient(), user, input)).status, 403, user);
  }
  assert.equal((await createCompanyAdmin(adminClient(), 'nobody', input)).status, 401);
  await t.sql(`update profiles set is_active = false where id = $1`, [t.ids.super]);
  assert.equal((await createCompanyAdmin(adminClient(), 'super', input)).status, 403);
  assert.deepEqual(await counts(), before);
});

test('unusable details create nothing', async () => {
  const before = await counts();
  for (const [change, error] of [
    [{ full_name: ' ' }, 'invalid'],
    [{ email: 'samer' }, 'invalid'],
    [{ password: 'short' }, 'weak_password'],
    [{ email: 'adminB@example.com' }, 'email_taken'],
    [{ company: { name: ' ' } }, 'invalid'],
    [{ company: null }, 'invalid'],
    [{ company: null, company_id: 'x' }, 'invalid'],
    [{ company: null, company_id: t.ids.adminA }, 'invalid'],
  ]) {
    const answer = await createCompanyAdmin(adminClient(), 'super', {
      ...newcomer, company: newCompany, ...change,
    });
    assert.equal(answer.body.error, error, JSON.stringify(change));
  }
  assert.equal((await createCompanyAdmin(adminClient(), 'super', null)).status, 400);
  assert.deepEqual(await counts(), before);
});

test('a failure halfway leaves neither the account nor the company', async () => {
  const before = await counts();
  await assert.rejects(createCompanyAdmin(adminClient({ failsToAssign: true }), 'super', {
    ...newcomer, company: newCompany,
  }));
  assert.deepEqual(await counts(), before);
});
