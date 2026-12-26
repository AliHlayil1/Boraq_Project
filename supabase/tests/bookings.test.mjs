// SRS 4.3, 8, 9 and 13: seats, bookings, payments and notifications.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  book, bookingState, bookSql, confirmedBooking, passenger, pay, useDatabase,
} from './support.mjs';

const t = useDatabase();

const refusesBooking = (user, message, passengers, { trip = 'tripA', method = 'electronic' } = {}) =>
  t.refuses(user, message, bookSql, [t.ids[trip], JSON.stringify(passengers), method]);

const notices = async () =>
  (await t.sql(`select title, content from notifications where user_id = $1
    order by created_at, id`, [t.ids.customer]));

test('a customer booking waits for payment and then for review', async () => {
  const booking = await book(t, 'customer', ['1', '2']);
  assert.deepEqual(await bookingState(t, booking), {
    status: 'pending', rejection_reason: null, source: 'customer', payment: 'pending',
    seats: ['1', '2'],
  });
  await t.refuses('adminA', 'booking_not_paid', `select confirm_booking($1)`, [booking]);
  await pay(t, 'customer', booking);
  const paid = await bookingState(t, booking);
  assert.deepEqual([paid.status, paid.payment], ['pending', 'paid']);
  await t.query('adminA', `select confirm_booking($1)`, [booking]);
  assert.equal((await bookingState(t, booking)).status, 'confirmed');
  assert.equal((await notices()).length, 2);
});

test('the total is the trip price per passenger and survives price changes', async () => {
  const booking = await book(t, 'customer', ['1', '2', '3']);
  await t.sql(`update trips set price_syp = 1 where id = $1`, [t.ids.tripA]);
  const row = await t.one(
    `select b.total_amount::int as total, p.amount::int as amount, b.passengers_count as count
     from bookings b join payments p on p.booking_id = b.id where b.id = $1`, [booking]);
  assert.deepEqual(row, { total: 450000, amount: 450000, count: 3 });
});

test('a booking holds one to six complete passengers', async () => {
  await refusesBooking('customer', 'passenger_count', []);
  await refusesBooking('customer', 'passenger_count', Array(7).fill(passenger()));
  await refusesBooking('customer', 'passenger_count', { full_name: 'x' });
  for (const field of ['full_name', 'phone', 'national_id']) {
    await refusesBooking('customer', 'passenger_incomplete', [{ ...passenger(), [field]: ' ' }]);
  }
  await book(t, 'customer', Array(6).fill(null));
});

test('a seat is never given twice', async () => {
  await book(t, 'customer', ['1']);
  await refusesBooking('customer2', 'seat_taken', [passenger('1')]);
  await refusesBooking('customer2', 'seat_taken', [passenger('2'), passenger('2')]);
  await refusesBooking('customer2', 'seat_unknown', [passenger('99')]);
  // The index holds even when the booking function is bypassed.
  await t.refuses(undefined, 'passengers_trip_seat_key',
    `insert into passengers (booking_id, trip_id, full_name, phone, national_id, seat_number)
     select booking_id, trip_id, full_name, phone, national_id, seat_number from passengers`);
});

test('automatic seats avoid taken and explicitly chosen ones', async () => {
  await book(t, 'customer', ['1']);
  const booking = await book(t, 'customer2', [null, '2', null]);
  assert.deepEqual((await bookingState(t, booking)).seats, ['2', '3', '4']);
  await refusesBooking('customer', 'no_seats_left', Array(5).fill(passenger()));
});

test('reserved seats are visible to visitors', async () => {
  await book(t, 'customer', ['5', '2']);
  const [trip] = await t.query(null, `select reserved_seats from public_trips where id = $1`,
    [t.ids.tripA]);
  assert.deepEqual(trip.reserved_seats, ['2', '5']);
});

test('who may book, and how', async () => {
  await refusesBooking(null, 'permission denied', [passenger()]);
  await refusesBooking('customer', 'payment_method', [passenger()], { method: 'cash' });
  await refusesBooking('assistantA', 'not_allowed', [passenger()]);
  await refusesBooking('super', 'not_allowed', [passenger()]);
  await refusesBooking('adminB', 'trip_unavailable', [passenger()], { method: 'cash' });
});

test('trips that departed cannot be booked', async () => {
  await t.db.exec(`set local session_replication_role = replica`); // Skips the trip checks.
  await t.sql(`update trips set departure_time = now() - interval '1 minute' where id = $1`,
    [t.ids.tripA]);
  await t.db.exec(`set local session_replication_role = origin`);
  await refusesBooking('customer', 'trip_unavailable', [passenger()]);
});

test('a cash office booking is confirmed and paid at once', async () => {
  for (const user of ['adminA', 'employeeA']) {
    const booking = await book(t, user, [null], { method: 'cash' });
    const state = await bookingState(t, booking);
    assert.deepEqual([state.status, state.payment, state.source], ['confirmed', 'paid', 'office']);
  }
});

test('an electronic office booking is confirmed by its payment', async () => {
  const booking = await book(t, 'employeeA', ['1']);
  assert.equal((await bookingState(t, booking)).status, 'pending');
  await pay(t, 'employeeA', booking);
  const state = await bookingState(t, booking);
  assert.deepEqual([state.status, state.payment], ['confirmed', 'paid']);
});

test('an office booking can belong to a customer account', async () => {
  const sql = `select create_booking($1, $2, 'cash', $3) as id`;
  const people = JSON.stringify([passenger()]);
  await t.query('adminA', sql, [t.ids.tripA, people, t.ids.customer]);
  assert.equal((await t.query('customer', `select * from bookings`)).length, 1);
  await t.refuses('adminA', 'customer_not_found', sql, [t.ids.tripA, people, t.ids.adminB]);
  await t.refuses('customer', 'not_allowed',
    `select create_booking($1, $2, 'electronic', $3)`, [t.ids.tripA, people, t.ids.customer2]);
});

test('a failed payment can be retried, a finished one cannot', async () => {
  const booking = await book(t, 'customer', ['1']);
  await pay(t, 'customer', booking, false);
  assert.equal((await bookingState(t, booking)).payment, 'failed');
  await pay(t, 'customer', booking);
  const attempts = await t.sql(`select status from payments order by status`);
  assert.deepEqual(attempts, [{ status: 'failed' }, { status: 'paid' }]);
  await t.refuses('customer', 'already_paid', `select pay_booking($1, true)`, [booking]);
});

test('only the customer or their company pays a booking', async () => {
  const booking = await book(t, 'customer', ['1']);
  for (const user of ['customer2', 'adminB', 'assistantA']) {
    await t.refuses(user, 'booking_not_found', `select pay_booking($1, true)`, [booking]);
  }
});

test('rejecting needs a reason, refunds in full, frees seats and explains', async () => {
  const booking = await book(t, 'customer', ['1', '2']);
  await pay(t, 'customer', booking);
  const reject = `select reject_booking($1, $2)`;
  await t.refuses('adminA', 'reason_required', reject, [booking, '  ']);
  await t.refuses('adminB', 'booking_not_found', reject, [booking, 'x']);
  await t.refuses('employeeA', 'booking_not_found', reject, [booking, 'x']);
  await t.query('adminA', reject, [booking, 'الرحلة ممتلئة']);
  assert.deepEqual(await bookingState(t, booking), {
    status: 'rejected', rejection_reason: 'الرحلة ممتلئة', source: 'customer',
    payment: 'refunded', seats: [null, null],
  });
  assert.match((await notices()).at(-1).content, /الرحلة ممتلئة/);
  await book(t, 'customer2', ['1']);
  await t.refuses('adminA', 'booking_not_pending', reject, [booking, 'x']);
  await t.refuses('customer', 'booking_not_pending', `select pay_booking($1, true)`, [booking]);
});

test('an unpaid booking is rejected without a refund', async () => {
  const booking = await book(t, 'customer', ['1']);
  await t.query('adminA', `select reject_booking($1, 'x')`, [booking]);
  assert.equal((await bookingState(t, booking)).payment, 'failed');
});

test('a cancellation request changes nothing until the admin approves', async () => {
  const booking = await confirmedBooking(t, ['1']);
  const request = `select request_booking_cancellation($1)`;
  const resolve = `select resolve_booking_cancellation($1, $2)`;
  await t.refuses('adminA', 'no_cancellation_request', resolve, [booking, true]);
  await t.refuses('customer2', 'booking_not_found', request, [booking]);
  await t.query('customer', request, [booking]);
  assert.equal((await bookingState(t, booking)).status, 'confirmed');
  await t.refuses('employeeA', 'booking_not_found', resolve, [booking, true]);

  await t.query('adminA', resolve, [booking, false]);
  assert.equal((await bookingState(t, booking)).status, 'confirmed');
  await t.query('customer', request, [booking]);
  await t.query('adminA', resolve, [booking, true]);
  const state = await bookingState(t, booking);
  // Refunds for cancelled confirmed bookings are outside Version 1.
  assert.deepEqual([state.status, state.payment, state.seats], ['cancelled', 'paid', [null]]);
});

test('a paid booking still under review is rejected, not cancelled, so it is refunded', async () => {
  const booking = await book(t, 'customer', ['1']);
  await pay(t, 'customer', booking);
  await t.query('customer', `select request_booking_cancellation($1)`, [booking]);
  await t.refuses('adminA', 'reject_to_refund',
    `select resolve_booking_cancellation($1, true)`, [booking]);
});

test('a customer moves only to a free, existing seat', async () => {
  const booking = await book(t, 'customer', ['1']);
  await book(t, 'customer2', ['2']);
  const { id } = await t.one(`select id from passengers where booking_id = $1`, [booking]);
  const move = `select change_seat($1, $2)`;
  await t.refuses('customer', 'seat_taken', move, [id, '2']);
  await t.refuses('customer', 'seat_unknown', move, [id, '99']);
  await t.refuses('customer2', 'booking_not_found', move, [id, '3']);
  await t.query('customer', move, [id, '3']);
  assert.deepEqual((await bookingState(t, booking)).seats, ['3']);
  await t.query('assistantA', `select start_trip($1)`, [t.ids.tripA]);
  await t.refuses('customer', 'trip_unavailable', move, [id, '4']);
});

test('nobody edits passengers, bookings or payments directly', async () => {
  await book(t, 'customer', ['1']);
  for (const user of ['customer', 'adminA', 'employeeA']) {
    for (const change of [
      `update passengers set full_name = 'x'`,
      `update bookings set status = 'confirmed'`,
      `update payments set status = 'paid'`,
      `delete from passengers`,
      `delete from bookings`,
    ]) {
      await t.refuses(user, 'permission denied', change);
    }
  }
});

test('cancelling a trip closes its bookings and refunds the paid ones', async () => {
  const confirmed = await confirmedBooking(t, ['1', '2']);
  const reviewed = await book(t, 'customer2', ['3']);
  await pay(t, 'customer2', reviewed);
  const unpaid = await book(t, 'customer2', ['4']);
  const cash = await book(t, 'employeeA', ['5'], { method: 'cash' });
  const rejected = await book(t, 'customer', ['6']);
  await t.query('adminA', `select reject_booking($1, 'x')`, [rejected]);
  await t.sql(`delete from notifications`);

  await t.query('adminA', `select cancel_trip($1)`, [t.ids.tripA]);
  for (const [booking, payment] of [
    [confirmed, 'refunded'], [reviewed, 'refunded'], [unpaid, 'failed'], [cash, 'refunded'],
  ]) {
    const state = await bookingState(t, booking);
    assert.deepEqual([state.status, state.payment], ['cancelled', payment]);
    assert.ok(state.seats.every((seat) => seat === null));
  }
  assert.equal((await bookingState(t, rejected)).status, 'rejected');
  const told = await t.sql(`select user_id, content from notifications`);
  assert.deepEqual(told.map((row) => row.user_id).sort(),
    [t.ids.customer, t.ids.customer2].sort());
  for (const { content } of told) assert.match(content, /المبلغ المدفوع كاملاً/);
  await t.refuses('adminA', 'booking_not_pending', `select confirm_booking($1)`, [reviewed]);
});

test('cancelling a trip leaves other trips alone', async () => {
  const booking = await confirmedBooking(t);
  await t.refuses('employeeA', 'not_allowed', `select cancel_trip($1)`, [t.ids.tripA]);
  await t.query('adminB', `select cancel_trip($1)`, [t.ids.tripB]);
  const state = await bookingState(t, booking);
  assert.deepEqual([state.status, state.payment], ['confirmed', 'paid']);
});

test('office staff change seats of office bookings only', async () => {
  const move = `select change_seat($1, $2)`;
  const passengerOf = async (booking) =>
    (await t.one(`select id from passengers where booking_id = $1`, [booking])).id;
  const office = await passengerOf(await book(t, 'adminA', ['1'], { method: 'cash' }));
  const own = await passengerOf(await book(t, 'customer', ['2']));
  await t.query('employeeA', move, [office, '3']);
  await t.refuses('employeeA', 'seat_taken', move, [office, '2']);
  await t.refuses('adminB', 'booking_not_found', move, [office, '4']);
  await t.refuses('assistantA', 'booking_not_found', move, [office, '4']);
  await t.refuses('adminA', 'booking_not_found', move, [own, '4']);
  await t.sql(`update passengers set is_boarded = true where id = $1`, [office]);
  await t.refuses('adminA', 'already_boarded', move, [office, '4']);
});

test('private data stays out of the ticket value', async () => {
  const booking = await book(t, 'customer', ['1']);
  const { qr_token: token } = await t.one(`select qr_token::text from bookings where id = $1`,
    [booking]);
  assert.match(token, /^[0-9a-f-]{36}$/);
  assert.notEqual(token, booking);
});
