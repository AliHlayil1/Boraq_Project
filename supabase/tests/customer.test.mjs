// SRS 7, 13.3 and 16.1: what the customer app reads, and trip reminders.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { book, confirmedBooking, createTrip, useDatabase } from './support.mjs';

const t = useDatabase();
const booked = `select * from booked_trips`;
const send = async () => (await t.one(`select private.send_trip_reminders() as n`)).n;
const reminders = () => t.sql(
  `select title, content from notifications
    where user_id = $1 and title in ('رحلتك بعد قليل', 'تذكير برحلتك القادمة')
    order by created_at`, [t.ids.customer]);
const departIn = (interval) => t.sql(
  `update trips set departure_time = now() + $2::interval,
     arrival_time = now() + $2::interval + interval '4 hours' where id = $1`,
  [t.ids.tripA, interval]);

test('visitors see the plate number with the bus', async () => {
  const [trip] = await t.query(null,
    `select bus_name, bus_plate from public_trips where id = $1`, [t.ids.tripA]);
  assert.deepEqual(trip, { bus_name: 'Bus', bus_plate: '100' });
});

test('customers read the trips they booked, and nobody else does', async () => {
  assert.deepEqual(await t.query('customer', booked), []);
  await book(t, 'customer', ['1', '2']);
  await book(t, 'customer2', ['3'], { trip: 'tripB' });

  const trips = await t.query('customer', booked);
  assert.equal(trips.length, 1);
  assert.equal(trips[0].id, t.ids.tripA);
  assert.equal(trips[0].company_name, 'Company A');
  assert.equal(trips[0].bus_plate, '100');
  assert.deepEqual(trips[0].reserved_seats, ['1', '2']);
  for (const user of ['super', 'adminA', 'employeeA', 'assistantA']) {
    assert.deepEqual(await t.query(user, booked), [], user);
  }
  await t.refuses(null, 'permission denied', booked);
  await t.refuses('customer', 'cannot|permission denied',
    `update booked_trips set price_syp = 1`);
});

test('a booked trip stays readable once it is no longer offered', async () => {
  await confirmedBooking(t, ['1']);
  await t.query('super', `select deactivate_company($1)`, [t.ids.A]);
  assert.equal((await t.query('customer', booked)).length, 1);

  await t.query('adminA', `select cancel_trip($1)`, [t.ids.tripA]);
  await t.query('super', `select deactivate_company($1)`, [t.ids.A]);
  const [trip] = await t.query('customer', booked);
  assert.equal(trip.status, 'cancelled');
  assert.equal(trip.company_name, 'Company A');
});

test('a deactivated customer reads nothing', async () => {
  await book(t, 'customer', ['1']);
  await t.sql(`update profiles set is_active = false where id = $1`, [t.ids.customer]);
  assert.deepEqual(await t.query('customer', booked), []);
});

test('each reminder is sent once, a day and three hours before', async () => {
  await departIn('25 hours');
  await confirmedBooking(t, ['1', '2']);
  assert.equal(await send(), 0);

  // Time passing, without moving the trip.
  const wait = async (interval) => {
    await t.sql(`set local session_replication_role = replica`);
    await departIn(interval);
    await t.sql(`set local session_replication_role = origin`);
  };
  await wait('23 hours');
  assert.equal(await send(), 1);
  assert.equal(await send(), 0);
  await wait('4 hours');
  assert.equal(await send(), 0);
  await wait('2 hours');
  assert.equal(await send(), 1);
  assert.equal(await send(), 0);

  const sent = await reminders();
  assert.deepEqual(sent.map((it) => it.title), ['تذكير برحلتك القادمة', 'رحلتك بعد قليل']);
  assert.match(sent[0].content, /دمشق – حلب/);
  await wait('-1 minutes');
  assert.equal(await send(), 0);
});

test('a late booking gets only the reminder that still applies', async () => {
  await departIn('2 hours');
  await confirmedBooking(t, ['1']);
  assert.equal(await send(), 1);
  assert.equal(await send(), 0);
  assert.deepEqual((await reminders()).map((it) => it.title), ['رحلتك بعد قليل']);
});

test('a trip that is moved is announced again', async () => {
  await departIn('20 hours');
  await confirmedBooking(t, ['1']);
  assert.equal(await send(), 1);
  await departIn('22 hours');
  assert.equal(await send(), 1);
});

test('only confirmed bookings of customers on coming trips are reminded', async () => {
  await departIn('20 hours');
  await book(t, 'customer', ['1']);
  await book(t, 'adminA', ['2'], { method: 'cash' });
  assert.equal(await send(), 0);
  await confirmedBooking(t, ['3']);
  await t.query('adminA', `select cancel_trip($1)`, [t.ids.tripA]);
  assert.equal(await send(), 0);
});

test('no application can send reminders or change what was sent', async () => {
  for (const user of [null, 'customer', 'employeeA', 'adminA', 'super']) {
    await t.refuses(user, 'permission denied', `select private.send_trip_reminders()`);
  }
  await t.refuses('customer', 'permission denied', `update bookings set reminded_hours = 3`);
});

test('a new customer account can book at once, and only as a customer', async () => {
  const { id } = await t.one(
    `insert into auth.users (email, raw_user_meta_data)
     values ('new@example.com', '{"full_name":"سارة","role":"company_admin"}') returning id`);
  t.ids.newcomer = id;
  assert.deepEqual(await t.query('newcomer', `select full_name, role from profiles`),
    [{ full_name: 'سارة', role: 'customer' }]);
  await book(t, 'newcomer', ['1']);
  const other = await t.as('adminA', () => createTrip(t, 'A'));
  assert.ok(other.id);
});
