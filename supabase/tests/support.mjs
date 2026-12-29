import { readdirSync, readFileSync } from 'node:fs';
import { after, before, beforeEach, afterEach } from 'node:test';
import assert from 'node:assert/strict';
import { PGlite } from '@electric-sql/pglite';

const migrations = new URL('../migrations/', import.meta.url);

// The parts of a Supabase project the migrations rely on, including its
// default of granting every new public object to the API roles.
const supabase = `
  create role anon nologin;
  create role authenticated nologin;
  create role service_role nologin bypassrls;
  create publication supabase_realtime;
  create schema auth;
  create table auth.users (
    id uuid primary key default gen_random_uuid(),
    email text,
    raw_user_meta_data jsonb not null default '{}'
  );
  create function auth.uid() returns uuid language sql stable as
    $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
  grant usage on schema auth, public to anon, authenticated, service_role;
  grant execute on function auth.uid() to anon, authenticated, service_role;
  alter default privileges in schema public
    grant all on tables to anon, authenticated, service_role;
  alter default privileges in schema public
    grant all on sequences to anon, authenticated, service_role;
  alter default privileges in schema public
    grant execute on functions to anon, authenticated, service_role;
`;

/** A 2+2 bus layout with seats numbered from 1. */
export function layout(rows) {
  const seats = [];
  for (let row = 1; row <= rows; row++) {
    for (let column = 1; column <= 4; column++) {
      seats.push({ number: `${seats.length + 1}`, row, column });
    }
  }
  return { rows, columns: 4, seats };
}

/**
 * Two companies, A and B, each with an admin, employee, assistant, driver and
 * eight-seat bus; two customers; a super admin; and one trip per company.
 */
const people = [
  ['super', 'super_admin', null],
  ['adminA', 'company_admin', 'A'],
  ['employeeA', 'employee', 'A'],
  ['assistantA', 'assistant', 'A'],
  ['assistantA2', 'assistant', 'A'],
  ['adminB', 'company_admin', 'B'],
  ['employeeB', 'employee', 'B'],
  ['assistantB', 'assistant', 'B'],
  ['customer', 'customer', null],
  ['customer2', 'customer', null],
];

/** Registers hooks giving each test a rolled-back copy of the fixtures. */
export function useDatabase() {
  const t = { ids: {} };

  t.sql = async (text, params) => (await t.db.query(text, params)).rows;
  t.one = async (text, params) => {
    const rows = await t.sql(text, params);
    assert.equal(rows.length, 1, `expected one row from: ${text}`);
    return rows[0];
  };

  /** Runs `action` as an API caller; `user` null is a visitor. */
  t.as = async (user, action) => {
    await t.sql(`select set_config('request.jwt.claim.sub', $1, true)`, [
      user ? t.ids[user] : '',
    ]);
    await t.db.exec(`set local role ${user ? 'authenticated' : 'anon'}`);
    try {
      return await action();
    } finally {
      await t.db.exec('reset role');
      await t.sql(`select set_config('request.jwt.claim.sub', '', true)`);
    }
  };

  /** Runs one query as `user`. */
  t.query = (user, text, params) => t.as(user, () => t.sql(text, params));

  /** Asserts that a query by `user` fails with `message`. */
  t.refuses = async (user, message, text, params) => {
    await t.db.exec('savepoint attempt');
    let error;
    try {
      await t.sql(`select set_config('request.jwt.claim.sub', $1, true)`, [
        user ? t.ids[user] : '',
      ]);
      if (user !== undefined) {
        await t.db.exec(`set local role ${user ? 'authenticated' : 'anon'}`);
      }
      await t.sql(text, params);
    } catch (caught) {
      error = caught;
    }
    await t.db.exec('rollback to savepoint attempt');
    assert.ok(error, `expected "${message}" but it succeeded: ${text}`);
    assert.match(error.message, new RegExp(message));
  };

  before(async () => {
    t.db = await PGlite.create();
    await t.db.exec(supabase);
    for (const file of readdirSync(migrations).sort()) {
      await t.db.exec(readFileSync(new URL(file, migrations), 'utf8'));
    }
    // Acting as a user lasts for one transaction.
    await t.db.exec('begin');
    await seed(t);
    await t.db.exec('commit');
  });
  beforeEach(() => t.db.exec('begin'));
  afterEach(() => t.db.exec('rollback'));
  after(() => t.db.close());
  return t;
}

async function seed(t) {
  for (const company of ['A', 'B']) {
    t.ids[company] = (
      await t.one(
        `insert into companies (name) values ($1) returning id`,
        [`Company ${company}`],
      )
    ).id;
  }
  for (const [name, role, company] of people) {
    const { id } = await t.one(
      `insert into auth.users (email, raw_user_meta_data)
       values ($1, jsonb_build_object('full_name', $2::text)) returning id`,
      [`${name}@example.com`, name],
    );
    t.ids[name] = id;
    await t.sql(`update profiles set role = $2, company_id = $3 where id = $1`, [
      id,
      role,
      company && t.ids[company],
    ]);
  }
  for (const company of ['A', 'B']) {
    t.ids[`bus${company}`] = (
      await t.one(
        `insert into buses (company_id, name, plate_number, total_seats, seat_layout)
         values ($1, 'Bus', '100', 8, $2) returning id`,
        [t.ids[company], layout(2)],
      )
    ).id;
    t.ids[`driver${company}`] = (
      await t.one(
        `insert into drivers (company_id, full_name, phone)
         values ($1, 'Driver', '0900') returning id`,
        [t.ids[company]],
      )
    ).id;
    t.ids[`trip${company}`] = (
      await t.as(`admin${company}`, () => createTrip(t, company))
    ).id;
  }
}

/** Creates a trip for tomorrow as the current caller. */
export function createTrip(t, company, changes = {}) {
  const trip = {
    bus: t.ids[`bus${company}`],
    driver: t.ids[`driver${company}`],
    assistant: t.ids[`assistant${company}`],
    origin: 'دمشق',
    destination: 'حلب',
    departsIn: '24 hours',
    arrivesIn: '28 hours',
    price: 150000,
    stops: [{ name: 'النبك', duration_minutes: 20 }],
    ...changes,
  };
  return t.one(
    `select create_trip($1, $2, $3, $4, $5, now() + $6::interval,
       now() + $7::interval, $8, $9) as id`,
    [
      trip.bus,
      trip.driver,
      trip.assistant,
      trip.origin,
      trip.destination,
      trip.departsIn,
      trip.arrivesIn,
      trip.price,
      JSON.stringify(trip.stops),
    ],
  );
}

export const passenger = (seat = null, name = 'Passenger') => ({
  full_name: name,
  phone: '0933',
  national_id: '01010101',
  seat_number: seat,
});

export const bookSql = `select create_booking($1, $2, $3) as id`;

/** Books `seats` (null means automatic) and returns the booking id. */
export async function book(t, user, seats, { trip = 'tripA', method = 'electronic' } = {}) {
  const [{ id }] = await t.query(user, bookSql, [
    t.ids[trip],
    JSON.stringify(seats.map((seat) => passenger(seat))),
    method,
  ]);
  return id;
}

export const pay = (t, user, booking, succeeds = true) =>
  t.query(user, `select pay_booking($1, $2)`, [booking, succeeds]);

/** A paid customer booking that the company has confirmed. */
export async function confirmedBooking(t, seats = ['1', '2']) {
  const booking = await book(t, 'customer', seats);
  await pay(t, 'customer', booking);
  await t.query('adminA', `select confirm_booking($1)`, [booking]);
  return booking;
}

export const bookingState = (t, booking) =>
  t.one(
    `select b.status, b.rejection_reason, b.source,
       (select p.status from payments p where p.booking_id = b.id
        order by p.created_at desc, p.id limit 1) as payment,
       (select json_agg(seat_number order by seat_number) from passengers
        where booking_id = b.id) as seats
     from bookings b where b.id = $1`,
    [booking],
  );
