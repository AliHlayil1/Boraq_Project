// SRS 4, 5, 6, 11 and 12: buses, drivers, trips, assistants and expenses.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { book, confirmedBooking, createTrip, layout, passenger, useDatabase } from './support.mjs';

const t = useDatabase();

const updateTrip = (changes = {}) => {
  const trip = {
    assistant: t.ids.assistantA, origin: 'دمشق', destination: 'حلب',
    departsIn: '24 hours', arrivesIn: '28 hours', price: 150000, stops: [], ...changes,
  };
  return [
    `select update_trip($1, $2, $3, $4, now() + $5::interval, now() + $6::interval, $7, $8)`,
    [t.ids.tripA, trip.assistant, trip.origin, trip.destination, trip.departsIn,
      trip.arrivesIn, trip.price, JSON.stringify(trip.stops)],
  ];
};

const refusesTrip = (message, changes) =>
  t.as('adminA', async () => {
    await t.db.exec('savepoint attempt');
    await assert.rejects(createTrip(t, 'A', changes), new RegExp(message));
    await t.db.exec('rollback to savepoint attempt');
  });

test('a trip is created with its rest stops in order', async () => {
  const { id } = await t.as('adminA', () =>
    createTrip(t, 'A', {
      stops: [
        { name: 'النبك', duration_minutes: 20 },
        { name: 'حمص', duration_minutes: 15 },
      ],
    }));
  const trip = await t.one(`select status, company_id, seat_layout from trips where id = $1`, [id]);
  assert.deepEqual(trip, { status: 'scheduled', company_id: t.ids.A, seat_layout: layout(2) });
  const stops = await t.sql(
    `select name from trip_rest_stops where trip_id = $1 order by position`, [id]);
  assert.deepEqual(stops.map((s) => s.name), ['النبك', 'حمص']);
});

test('invalid trips are refused', async () => {
  await refusesTrip('trips_cities_differ', { destination: 'دمشق' });
  await refusesTrip('trips_arrival_after_departure', { arrivesIn: '24 hours' });
  await refusesTrip('trips_price_syp_check', { price: 0 });
  await refusesTrip('departure_in_past', { departsIn: '-1 hour' });
  await refusesTrip('rest_stops', { stops: [{ name: ' ', duration_minutes: 5 }] });
  await refusesTrip('rest_stops', { stops: [{ name: 'x', duration_minutes: 0 }] });
  await refusesTrip('null value', { assistant: null });
});

test('bus, driver and assistant must belong to the company', async () => {
  await refusesTrip('foreign key|bus_unavailable', { bus: t.ids.busB });
  await refusesTrip('foreign key|driver_unavailable', { driver: t.ids.driverB });
  await refusesTrip('foreign key|assistant_unavailable', { assistant: t.ids.assistantB });
  await refusesTrip('assistant_unavailable', { assistant: t.ids.employeeA });
});

test('inactive buses, drivers and assistants cannot be assigned', async () => {
  await t.query('adminA', `update buses set is_active = false`);
  await refusesTrip('bus_unavailable');
  await t.query('adminA', `update buses set is_active = true`);
  await t.query('adminA', `update drivers set is_active = false`);
  await refusesTrip('driver_unavailable');
  await t.query('adminA', `update drivers set is_active = true`);
  await t.query('adminA', `select set_account_active($1, false)`, [t.ids.assistantA]);
  await refusesTrip('assistant_unavailable');
});

test('details can change while scheduled, but never the bus or driver', async () => {
  await t.query('adminA', ...updateTrip({
    price: 160000, assistant: t.ids.assistantA2,
    stops: [{ name: 'حمص', duration_minutes: 10 }],
  }));
  const trip = await t.one(`select price_syp::int as price, assistant_id from trips where id = $1`,
    [t.ids.tripA]);
  assert.deepEqual(trip, { price: 160000, assistant_id: t.ids.assistantA2 });
  assert.deepEqual(
    await t.sql(`select name from trip_rest_stops where trip_id = $1`, [t.ids.tripA]),
    [{ name: 'حمص' }],
  );
  for (const column of ['bus_id', 'driver_id', 'status', 'company_id']) {
    await t.refuses('adminA', 'permission denied', `update trips set ${column} = null`);
  }
  await t.refuses('adminB', 'trip_not_found', ...updateTrip());
});

test('a trip with bookings keeps its cities', async () => {
  await book(t, 'customer', ['1']);
  await t.refuses('adminA', 'trip_has_bookings', ...updateTrip({ destination: 'حمص' }));
  await t.query('adminA', ...updateTrip({ departsIn: '25 hours' }));
});

test('only the assigned assistant starts and ends a trip', async () => {
  const start = `select start_trip($1)`;
  const end = `select end_trip($1)`;
  for (const user of ['assistantA2', 'assistantB', 'adminA', 'customer']) {
    await t.refuses(user, 'not_allowed', start, [t.ids.tripA]);
  }
  await t.refuses('assistantA', 'trip_not_ongoing', end, [t.ids.tripA]);
  await t.query('assistantA', start, [t.ids.tripA]);
  await t.refuses('assistantA', 'trip_not_scheduled', start, [t.ids.tripA]);
  await t.refuses('adminA', 'trip_not_scheduled', ...updateTrip());
  await t.query('assistantA', end, [t.ids.tripA]);
  const trip = await t.one(
    `select status, started_at is not null as started, ended_at is not null as ended
     from trips where id = $1`, [t.ids.tripA]);
  assert.deepEqual(trip, { status: 'completed', started: true, ended: true });
});

test('cancelling a trip notifies its customers once and only before it starts', async () => {
  await confirmedBooking(t, ['1', '2']);
  await t.sql(`delete from notifications`);
  await t.refuses('adminB', 'not_allowed', `select cancel_trip($1)`, [t.ids.tripA]);
  await t.query('adminA', `select cancel_trip($1)`, [t.ids.tripA]);
  assert.deepEqual(await t.sql(`select user_id from notifications`), [{ user_id: t.ids.customer }]);
  await t.refuses('adminA', 'trip_not_scheduled', `select cancel_trip($1)`, [t.ids.tripA]);
  await t.refuses('assistantA', 'trip_not_scheduled', `select start_trip($1)`, [t.ids.tripA]);
  assert.deepEqual(
    await t.query(null, `select id from public_trips where id = $1`, [t.ids.tripA]), []);
});

test('seat layouts must be complete and unambiguous', async () => {
  const refused = async (seatLayout, total = 8) =>
    t.refuses('adminA', 'buses_seat_layout_valid',
      `update buses set seat_layout = $1, total_seats = $2`, [seatLayout, total]);
  const good = layout(2);
  await refused(good, 9);
  await refused({ ...good, seats: good.seats.map((s) => ({ ...s, number: '1' })) });
  await refused({ ...good, seats: good.seats.map((s) => ({ ...s, row: 1, column: 1 })) });
  await refused({ ...good, rows: 1 });
  await refused({ ...good, seats: good.seats.map((s) => ({ ...s, number: ' ' })) });
  await refused({ rows: 2, columns: 4 });
  await refused({ rows: 2, columns: 4, seats: 'none' });
  // 2+1 with an aisle column is a valid custom layout.
  await t.query('adminA', `update buses set seat_layout = $1, total_seats = 3`, [{
    rows: 1, columns: 4,
    seats: [1, 2, 4].map((column) => ({ number: `A${column}`, row: 1, column })),
  }]);
});

test('a layout change reaches empty trips but not booked ones', async () => {
  const { id: empty } = await t.as('adminA', () => createTrip(t, 'A', { departsIn: '48 hours', arrivesIn: '50 hours' }));
  await book(t, 'customer', ['8']);
  await t.query('adminA', `update buses set seat_layout = $1, total_seats = 4`, [layout(1)]);
  const layoutOf = async (id) =>
    (await t.one(`select seat_layout from trips where id = $1`, [id])).seat_layout;
  assert.deepEqual(await layoutOf(t.ids.tripA), layout(2));
  assert.deepEqual(await layoutOf(empty), layout(1));
});

test('plates are unique within a company only', async () => {
  await t.refuses('adminA', 'buses_company_id_plate_number_key',
    `insert into buses (company_id, name, plate_number, total_seats, seat_layout)
     values ($1, 'Other', '100', 4, $2)`, [t.ids.A, layout(1)]);
});

test('expenses need a type, amount and description', async () => {
  const add = `insert into expenses (trip_id, type, amount, description) values ($1, $2, $3, $4)`;
  await t.query('adminA', add, [t.ids.tripA, 'وقود', 5000, 'ديزل']);
  await t.refuses('adminA', 'expenses_type_check', add, [t.ids.tripA, ' ', 1, 'x']);
  await t.refuses('adminA', 'expenses_amount_check', add, [t.ids.tripA, 'x', 0, 'x']);
  await t.refuses('adminA', 'expenses_description_check', add, [t.ids.tripA, 'x', 1, '']);
});

test('an assistant scans a valid ticket and boards each passenger once', async () => {
  const booking = await confirmedBooking(t, ['1', '2']);
  const { qr_token: token } = await t.one(`select qr_token from bookings where id = $1`, [booking]);
  const scan = `select * from scan_booking($1)`;
  const board = `select board_passenger($1)`;

  const passengers = await t.query('assistantA', scan, [token]);
  assert.deepEqual(passengers.map((p) => [p.seat_number, p.is_boarded]), [['1', false], ['2', false]]);
  assert.ok(!('national_id' in passengers[0]));

  for (const user of ['assistantA2', 'assistantB', 'adminA', 'customer']) {
    await t.refuses(user, 'ticket_invalid', scan, [token]);
    await t.refuses(user, 'ticket_invalid', board, [passengers[0].passenger_id]);
  }
  await t.query('assistantA', board, [passengers[0].passenger_id]);
  await t.refuses('assistantA', 'already_boarded', board, [passengers[0].passenger_id]);
  const boarded = await t.query('assistantA', scan, [token]);
  assert.deepEqual(boarded.map((p) => p.is_boarded), [true, false]);
});

test('unconfirmed bookings and cancelled trips have no valid ticket', async () => {
  const token = async (booking) =>
    (await t.one(`select qr_token from bookings where id = $1`, [booking])).qr_token;
  const scan = `select * from scan_booking($1)`;
  const pending = await book(t, 'customer', ['3']);
  await t.refuses('assistantA', 'ticket_invalid', scan, [await token(pending)]);
  const confirmed = await confirmedBooking(t);
  await t.query('adminA', `select cancel_trip($1)`, [t.ids.tripA]);
  await t.refuses('assistantA', 'ticket_invalid', scan, [await token(confirmed)]);
  await t.refuses('customer2', 'trip_unavailable', `select create_booking($1, $2, 'electronic')`,
    [t.ids.tripA, JSON.stringify([passenger('5')])]);
});
