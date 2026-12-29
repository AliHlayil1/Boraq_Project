// What a company is told about its customers (user's decision of 2026-12-26).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { book, bookSql, confirmedBooking, passenger, pay, useDatabase } from './support.mjs';

const t = useDatabase();
const staff = ['adminA', 'employeeA', 'assistantA', 'assistantA2', 'adminB', 'employeeB',
  'assistantB', 'super'];
const forget = () => t.sql(`delete from notifications`);

/** The titles each member of staff received, read as that person. */
async function told() {
  const result = {};
  for (const user of staff) {
    const rows = await t.query(user, `select title from notifications order by created_at, id`);
    if (rows.length > 0) result[user] = rows.map((row) => row.title);
  }
  return result;
}
const contentFor = async (user) =>
  (await t.query(user, `select content from notifications`)).map((row) => row.content);
const reference = async (booking) =>
  `#BRQ-${(await t.one(`select number from bookings where id = $1`, [booking])).number}`;

test('a customer booking is announced to the admin and employees of its company', async () => {
  const booking = await book(t, 'customer', ['1', '2']);
  assert.deepEqual(await told(), { adminA: ['حجز جديد'], employeeA: ['حجز جديد'] });
  assert.deepEqual(await contentFor('employeeA'),
    [`الحجز ${await reference(booking)} لرحلة دمشق – حلب، عدد المسافرين: 2.`]);
  assert.deepEqual((await t.query('customer', `select title from notifications`)),
    [{ title: 'تم إنشاء الحجز' }]);
});

test('office bookings and their payments are not announced', async () => {
  await book(t, 'employeeA', ['1'], { method: 'cash' });
  const booking = await book(t, 'employeeA', ['2']);
  await pay(t, 'employeeA', booking);
  assert.deepEqual(await told(), {});
});

test('a refused booking is not announced', async () => {
  await t.refuses('customer', 'seat_taken', bookSql,
    [t.ids.tripA, JSON.stringify([passenger('1'), passenger('1')]), 'electronic']);
  assert.deepEqual(await told(), {});
});

test('a payment to confirm is announced to the admin alone', async () => {
  const booking = await book(t, 'customer', ['1', '2']);
  await forget();
  await pay(t, 'customer', booking, false);
  assert.deepEqual(await told(), {});
  await pay(t, 'customer', booking);
  assert.deepEqual(await told(), { adminA: ['دفعة بانتظار التأكيد'] });
  assert.deepEqual(await contentFor('adminA'),
    [`دُفع 300,000 ل.س للحجز ${await reference(booking)}. راجع الحجز لتأكيده أو رفضه.`]);
});

test('a cancellation request is announced once, and again after it was declined', async () => {
  const booking = await confirmedBooking(t);
  await forget();
  const request = () => t.query('customer', `select request_booking_cancellation($1)`, [booking]);
  const once = { adminA: ['طلب إلغاء حجز'], employeeA: ['طلب إلغاء حجز'] };
  await request();
  await request();
  assert.deepEqual(await told(), once);
  await forget();
  await t.query('adminA', `select resolve_booking_cancellation($1, false)`, [booking]);
  assert.deepEqual(await told(), {});
  await request();
  assert.deepEqual(await told(), once);
});

test('deactivated staff are not told', async () => {
  await t.sql(`update profiles set is_active = false where id = $1`, [t.ids.employeeA]);
  await book(t, 'customer', ['1']);
  assert.deepEqual(
    await t.sql(`select user_id from notifications where title = 'حجز جديد'`),
    [{ user_id: t.ids.adminA }]);
});

test('new notifications are sent to the apps at once', async () => {
  assert.deepEqual(
    await t.sql(`select tablename from pg_publication_tables where pubname = 'supabase_realtime'`),
    [{ tablename: 'notifications' }]);
});
