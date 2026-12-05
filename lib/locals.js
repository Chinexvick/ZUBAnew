// Ask Locals: people who said yes to travellers' questions, shown only once their ID is verified,
// and only to someone who has said they want to visit that country.
import { sql } from './db.js';
import { fail, limit, readBody, requireUser } from './core.js';

const q = (req) => new URL(req.url, 'http://x').searchParams;
const clean = (v, n) => String(v ?? '').replace(/[<>]/g, '').trim().slice(0, n);

async function notify(userId, text, data = {}) {
  await sql`insert into notifications (user_id, kind, text, data) values (${userId}, 'local', ${text}, ${JSON.stringify(data)})`;
}

/** POST /zl/locals/opt {on, country, people} */
export async function opt(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  if (b.on === false) {
    await sql`delete from zl_locals where user_id = ${u.id}`;
    return { on: false };
  }
  const country = clean(b.country, 50);
  if (country.length < 2) fail(400, 'Tell us your country');
  await sql`insert into zl_locals (user_id, country, people) values (${u.id}, ${country}, ${clean(b.people, 60)})
            on conflict (user_id) do update set country = excluded.country, people = excluded.people`;
  const [k] = await sql`select status from zl_kyc where user_id = ${u.id}`;
  return { on: true, verified: k?.status === 'successful' };
}
/** GET /zl/locals/me — am I opted in, am I verified */
export async function me(req) {
  const u = await requireUser(req);
  const [l] = await sql`select country, people from zl_locals where user_id = ${u.id}`;
  const [k] = await sql`select status from zl_kyc where user_id = ${u.id}`;
  const wish = await sql`select country from zl_wish where user_id = ${u.id} order by at desc`;
  return { on: !!l, country: l?.country || '', people: l?.people || '', verified: k?.status === 'successful', wish: wish.map((w) => w.country) };
}
/** POST /zl/wish {country, on} — "I want to visit" */
export async function wish(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  const country = clean(b.country, 50);
  if (!country) fail(400, 'Pick a country');
  if (b.on === false) await sql`delete from zl_wish where user_id = ${u.id} and country = ${country}`;
  else await sql`insert into zl_wish (user_id, country) values (${u.id}, ${country}) on conflict do nothing`;
  return { ok: true };
}
/** GET /zl/locals/people?country= — verified locals in a country you want to visit */
export async function people(req) {
  const u = await requireUser(req);
  const country = clean(q(req).get('country'), 50);
  const wishes = await sql`select country from zl_wish where user_id = ${u.id}`;
  const mine = wishes.map((w) => w.country);
  if (!country) return { wish: mine, people: [] };
  if (!mine.includes(country)) return { wish: mine, needWish: true, people: [] };
  const rows = await sql`select u.username, u.name, u.photo_url, l.country, l.people,
      (select count(*)::int from zl_local_q x where x.to_id = l.user_id and x.answer is not null) answered
    from zl_locals l join users u on u.id = l.user_id join zl_kyc k on k.user_id = l.user_id and k.status = 'successful'
    where lower(l.country) = lower(${country}) and l.user_id <> ${u.id}
    order by answered desc, random() limit 30`;
  return { wish: mine, people: rows.map((r) => ({ u: r.username, n: r.name, ph: r.photo_url, country: r.country, tribe: r.people, answered: r.answered })) };
}
/** POST /zl/locals/ask {to, text} */
export async function ask(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`lask:${u.id}`, 20, 86400);
  const text = clean(b.text, 600);
  if (text.length < 5) fail(400, 'Write your question');
  const [t] = await sql`select u.id, l.country from users u join zl_locals l on l.user_id = u.id join zl_kyc k on k.user_id = u.id and k.status = 'successful' where u.username = ${String(b.to || '').toLowerCase()}`;
  if (!t) fail(404, 'That person is not available');
  const [w] = await sql`select 1 from zl_wish where user_id = ${u.id} and lower(country) = lower(${t.country})`;
  if (!w) fail(403, `You can ask people in places you want to visit. Add ${t.country} to your wish list first.`);
  const [r] = await sql`insert into zl_local_q (from_id, to_id, country, text) values (${u.id}, ${t.id}, ${t.country}, ${text}) returning id`;
  await notify(t.id, `${u.name || u.username} asked you about ${t.country}`, { local: r.id });
  return { id: r.id };
}
/** POST /zl/locals/answer {id, text} */
export async function answer(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  const text = clean(b.text, 1200);
  if (text.length < 2) fail(400, 'Write your answer');
  const [r] = await sql`update zl_local_q set answer = ${text}, answered_at = now() where id = ${Number(b.id)} and to_id = ${u.id} and answer is null returning from_id, country`;
  if (!r) fail(404, 'Question not found');
  await notify(r.from_id, `A local in ${r.country} answered your question`, { local: Number(b.id) });
  return { ok: true };
}
/** GET /zl/locals/inbox — what I was asked, and what I asked */
export async function inbox(req) {
  const u = await requireUser(req);
  const [got, sent] = await Promise.all([
    sql`select x.id, x.text, x.answer, x.country, x.created_at, f.username, f.name from zl_local_q x join users f on f.id = x.from_id where x.to_id = ${u.id} order by x.id desc limit 40`,
    sql`select x.id, x.text, x.answer, x.country, x.created_at, t.username, t.name from zl_local_q x join users t on t.id = x.to_id where x.from_id = ${u.id} order by x.id desc limit 40`,
  ]);
  const m = (r) => ({ id: r.id, text: r.text, answer: r.answer, country: r.country, at: +new Date(r.created_at), u: r.username, n: r.name });
  return { got: got.map(m), sent: sent.map(m) };
}

/** POST /zl/waitlist {feature} — "tell me when it opens" */
export async function waitlist(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  const feature = ['games', 'bills', 'flights', 'hotels'].includes(b.feature) ? b.feature : fail(400, 'Unknown feature');
  await sql`insert into zl_waitlist (user_id, feature) values (${u.id}, ${feature}) on conflict do nothing`;
  return { ok: true };
}
