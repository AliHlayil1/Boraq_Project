// SRS 2, 3 and 16.1: roles, accounts and company isolation.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { book, confirmedBooking, layout, useDatabase } from './support.mjs';

const t = useDatabase();

const companyTables = {
  buses: 'company_id',
  drivers: 'company_id',
  trips: 'company_id',
};

test('every table has row level security', async () => {
  const open = await t.sql(
    `select relname from pg_class
     where relnamespace = 'public'::regnamespace and relkind = 'r'
       and not relrowsecurity`,
  );
  assert.deepEqual(open, []);
});

test('the schema has the eleven SRS tables', async () => {
  const tables = await t.sql(
    `select relname from pg_class where relnamespace = 'public'::regnamespace
     and relkind = 'r' order by relname`,
  );
  assert.deepEqual(
    tables.map((row) => row.relname),
    [
      'bookings', 'buses', 'companies', 'drivers', 'expenses', 'notifications',
      'passengers', 'payments', 'profiles', 'trip_rest_stops', 'trips',
    ],
  );
});

test('company staff see only their own company', async () => {
  for (const user of ['adminA', 'employeeA']) {
    for (const [table, column] of Object.entries(companyTables)) {
      const rows = await t.query(user, `select ${column} as company from ${table}`);
      assert.deepEqual(rows, [{ company: t.ids.A }], `${user} on ${table}`);
    }
  }
});

test('bookings, passengers, payments and expenses stay inside the company', async () => {
  await book(t, 'customer', ['1']);
  await t.query(
    'adminA',
    `insert into expenses (trip_id, type, amount, description)
     values ($1, 'وقود', 5000, 'ديزل')`,
    [t.ids.tripA],
  );
  for (const table of ['bookings', 'passengers', 'payments', 'expenses']) {
    const mine = await t.query('adminA', `select * from ${table}`);
    assert.equal(mine.length, 1, `adminA on ${table}`);
    const theirs = await t.query('adminB', `select * from ${table}`);
    assert.equal(theirs.length, 0, `adminB on ${table}`);
  }
});

test('an admin cannot write into another company', async () => {
  await t.refuses(
    'adminA', 'row-level security',
    `insert into drivers (company_id, full_name, phone) values ($1, 'X', '1')`,
    [t.ids.B],
  );
  await t.refuses(
    'adminA', 'row-level security',
    `insert into expenses (trip_id, type, amount, description) values ($1, 'x', 1, 'x')`,
    [t.ids.tripB],
  );
  const changed = await t.query(
    'adminA',
    `update buses set name = 'stolen' where company_id = $1 returning id`,
    [t.ids.B],
  );
  assert.deepEqual(changed, []);
  await t.refuses(
    'adminA', 'permission denied',
    `update drivers set company_id = $1`,
    [t.ids.B],
  );
});

test('employees read operations but manage nothing except bookings', async () => {
  await t.refuses(
    'employeeA', 'row-level security',
    `insert into drivers (company_id, full_name, phone) values ($1, 'X', '1')`,
    [t.ids.A],
  );
  await t.refuses('employeeA', 'not_allowed', `select cancel_trip($1)`, [t.ids.tripA]);
  assert.deepEqual(await t.query('employeeA', `select * from expenses`), []);
  await t.refuses(
    'employeeA', 'not_allowed',
    `select create_trip($1, $2, $3, 'a', 'b', now() + '1 day', now() + '2 days', 1)`,
    [t.ids.busA, t.ids.driverA, t.ids.assistantA],
  );
  await t.refuses(
    'employeeA', 'trip_not_found',
    `select update_trip($1, $2, 'a', 'b', now() + '1 day', now() + '2 days', 1, '[]')`,
    [t.ids.tripA, t.ids.assistantA],
  );
});

test('drivers are managed by their company admin only', async () => {
  const { id } = (await t.query(
    'adminA',
    `insert into drivers (company_id, full_name, phone, license_number, is_active)
     values ($1, 'Second', '0911', null, true) returning id`,
    [t.ids.A],
  ))[0];
  const edit = `update drivers set full_name = 'Edited', phone = '0922',
    license_number = '77', is_active = false where id = $1 returning id`;
  for (const user of ['employeeA', 'adminB']) {
    assert.deepEqual(await t.query(user, edit, [id]), [], user);
  }
  assert.deepEqual(await t.query('adminA', edit, [id]), [{ id }]);
  assert.deepEqual(
    await t.one(`select full_name, license_number, is_active from drivers where id = $1`, [id]),
    { full_name: 'Edited', license_number: '77', is_active: false },
  );
  for (const [name, phone] of [[' ', '1'], ['X', ' ']]) {
    await t.refuses(
      'adminA', 'check constraint',
      `insert into drivers (company_id, full_name, phone) values ($1, $2, $3)`,
      [t.ids.A, name, phone],
    );
  }
});

test('a new account is always a customer, whatever it asks for', async () => {
  const { id } = await t.one(
    `insert into auth.users (raw_user_meta_data)
     values ('{"full_name": "Eve", "role": "super_admin"}') returning id`,
  );
  const profile = await t.one(`select role, company_id, full_name from profiles where id = $1`, [id]);
  assert.deepEqual(profile, { role: 'customer', company_id: null, full_name: 'Eve' });
});

test('users edit their own details but not their role, company or status', async () => {
  await t.query('customer', `update profiles set phone = '0999' where id = $1`, [t.ids.customer]);
  const { phone } = await t.one(`select phone from profiles where id = $1`, [t.ids.customer]);
  assert.equal(phone, '0999');
  for (const column of [`role = 'super_admin'`, `company_id = null`, `is_active = true`]) {
    await t.refuses('customer', 'permission denied', `update profiles set ${column}`);
  }
  const others = await t.query(
    'customer', `update profiles set phone = '1' where id = $1 returning id`, [t.ids.customer2],
  );
  assert.deepEqual(others, []);
});

test('roles must match company membership', async () => {
  await t.refuses(undefined, 'profiles_company_matches_role',
    `update profiles set company_id = null where id = $1`, [t.ids.adminA]);
  await t.refuses(undefined, 'profiles_company_matches_role',
    `update profiles set company_id = $2 where id = $1`, [t.ids.customer, t.ids.A]);
  await t.refuses(undefined, 'profiles_role_check',
    `update profiles set role = 'driver' where id = $1`, [t.ids.adminA]);
});

test('a company admin deactivates own staff only, which ends their access', async () => {
  const set = `select set_account_active($1, $2)`;
  await t.query('adminA', set, [t.ids.employeeA, false]);
  assert.deepEqual(await t.query('employeeA', `select * from trips`), []);
  await t.query('adminA', set, [t.ids.employeeA, true]);
  assert.equal((await t.query('employeeA', `select * from trips`)).length, 1);

  await t.refuses('adminA', 'not_allowed', set, [t.ids.employeeB, false]);
  await t.refuses('adminA', 'not_allowed', set, [t.ids.adminA, false]);
  await t.refuses('employeeA', 'not_allowed', set, [t.ids.assistantA, false]);
});

test('the super admin manages companies and their admins', async () => {
  await t.query('super', `insert into companies (name) values ('New')`);
  await t.query('super', `select set_account_active($1, false)`, [t.ids.adminA]);
  assert.deepEqual(await t.query('adminA', `select * from trips`), []);
  await t.refuses('super', 'not_allowed', `select set_account_active($1, false)`, [t.ids.employeeB]);
  await t.refuses('adminB', 'row-level security', `insert into companies (name) values ('New')`);
});

test('a deactivated company stops operating and disappears from browsing', async () => {
  await t.query('super', `select deactivate_company($1)`, [t.ids.A]);
  assert.deepEqual(await t.query('adminA', `select * from trips`), []);
  const companies = await t.query(null, `select distinct company_id from public_trips`);
  assert.deepEqual(companies, [{ company_id: t.ids.B }]);
  assert.equal((await t.query(null, `select id from companies`)).length, 1);
});

test('visitors browse upcoming trips and nothing private', async () => {
  const trips = await t.query(
    null,
    `select company_name, bus_name, total_seats, reserved_seats, seat_layout, price_syp
     from public_trips where origin_city = 'دمشق' and company_id = $1`,
    [t.ids.A],
  );
  assert.equal(trips.length, 1);
  assert.deepEqual(trips[0].reserved_seats, []);
  assert.deepEqual(trips[0].seat_layout, layout(2));
  const stops = await t.query(null, `select name, duration_minutes from trip_rest_stops
    where trip_id = $1`, [t.ids.tripA]);
  assert.deepEqual(stops, [{ name: 'النبك', duration_minutes: 20 }]);

  for (const table of [
    'trips', 'buses', 'drivers', 'profiles', 'bookings', 'passengers', 'payments', 'expenses',
    'notifications',
  ]) {
    await t.refuses(null, 'permission denied', `select * from ${table}`);
  }
  await t.refuses(null, 'permission denied|cannot insert', `insert into public_trips (id) values (null)`);
});

test('nobody can call the internal helpers that change data', async () => {
  const callable = await t.sql(
    `select proname from pg_proc
     where pronamespace = 'private'::regnamespace and provolatile = 'v'
       and has_function_privilege('authenticated', oid, 'execute')`,
  );
  // It runs with the caller's own rights, so policies still apply.
  assert.deepEqual(callable, [{ proname: 'save_rest_stops' }]);
});

test('visitors can call no function', async () => {
  const callable = await t.sql(
    `select proname from pg_proc where pronamespace = 'public'::regnamespace
     and has_function_privilege('anon', oid, 'execute')`,
  );
  assert.deepEqual(callable, []);
});

test('customers see only their own bookings, passengers and payments', async () => {
  await book(t, 'customer', ['1']);
  for (const table of ['bookings', 'passengers', 'payments']) {
    assert.equal((await t.query('customer', `select * from ${table}`)).length, 1);
    assert.equal((await t.query('customer2', `select * from ${table}`)).length, 0);
  }
  assert.deepEqual(await t.query('customer', `select * from drivers`), []);
});

test('assistants see the trips and passengers assigned to them', async () => {
  await confirmedBooking(t);
  assert.equal((await t.query('assistantA', `select * from trips`)).length, 1);
  assert.equal((await t.query('assistantA', `select * from passengers`)).length, 2);
  for (const other of ['assistantA2', 'assistantB']) {
    assert.equal((await t.query(other, `select * from passengers`)).length, 0);
  }
  assert.deepEqual(await t.query('assistantA2', `select * from trips`), []);
  // The QR value must come from the customer's ticket.
  assert.deepEqual(await t.query('assistantA', `select * from bookings`), []);
});

test('assistants reach the drivers of their own trips only', async () => {
  const drivers = `select * from assigned_trip_drivers`;
  assert.deepEqual(await t.query('assistantA', drivers), [
    { trip_id: t.ids.tripA, full_name: 'Driver', phone: '0900' },
  ]);
  for (const user of ['assistantA2', 'adminA', 'employeeA', 'customer', 'super']) {
    assert.deepEqual(await t.query(user, drivers), []);
  }
  await t.refuses(null, 'permission denied', drivers);
  assert.deepEqual(await t.query('assistantA', `select * from drivers`), []);
  await t.query('adminA', `select set_account_active($1, false)`, [t.ids.assistantA]);
  assert.deepEqual(await t.query('assistantA', drivers), []);
});

test('users read and mark only their own notifications', async () => {
  await book(t, 'customer', ['1']);
  assert.equal((await t.query('customer', `select * from notifications`)).length, 1);
  assert.equal((await t.query('customer2', `select * from notifications`)).length, 0);
  await t.query('customer', `update notifications set is_read = true`);
  assert.deepEqual(
    await t.sql(`select distinct user_id = $1 as own, is_read from notifications order by own`,
      [t.ids.customer]),
    [{ own: false, is_read: false }, { own: true, is_read: true }]);
  await t.refuses('customer', 'permission denied', `update notifications set title = 'x'`);
  await t.refuses('customer', 'permission denied',
    `insert into notifications (user_id, title, content) values ($1, 'x', 'x')`,
    [t.ids.customer2]);
});

test('trusted server code can assign a staff role', async () => {
  await t.db.exec('set local role service_role');
  await t.sql(`update profiles set role = 'employee', company_id = $2 where id = $1`, [
    t.ids.customer2, t.ids.A,
  ]);
  await t.db.exec('reset role');
  assert.equal((await t.query('customer2', `select * from trips`)).length, 1);
});
