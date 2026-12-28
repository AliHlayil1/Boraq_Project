import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { useDatabase } from './support.mjs';

const t = useDatabase();
const script = readFileSync(
  new URL('../setup/first_company.sql', import.meta.url),
  'utf8',
);

/** The script for these accounts, whatever values the file holds now. */
const scriptFor = (admin, assistant) =>
  script
    .replace(/(v_admin_email text := )'.*?'/, `$1'${admin}@example.com'`)
    .replace(/(v_assistant_email text := )'.*?'/, `$1'${assistant}@example.com'`);

test('the setup script gives a new administrator a company ready for trips', async () => {
  await t.db.exec(scriptFor('customer', 'customer2'));
  const count = async (table) => (await t.query('customer', `select * from ${table}`)).length;
  assert.equal(await count('buses'), 1);
  assert.equal(await count('drivers'), 1);
  assert.equal(await count('trips'), 0);

  await t.query(
    'customer',
    `select create_trip(
       (select id from buses), (select id from drivers),
       (select id from profiles where role = 'assistant'),
       'دمشق', 'حلب', now() + interval '1 day', now() + interval '2 days', 1000
     )`,
  );
  assert.equal(await count('trips'), 1);
  assert.equal((await t.query('customer2', 'select * from trips')).length, 1);
});

test('the setup script refuses unknown and already assigned accounts', async () => {
  await t.refuses(undefined, 'No new user', scriptFor('customer', 'nobody'));
  await t.refuses(undefined, 'No new user', scriptFor('customer', 'super'));
});
