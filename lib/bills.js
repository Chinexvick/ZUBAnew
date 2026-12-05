// ZuaLingo Bills: airtime, data, electricity, cable TV and more, paid from the person's card and bought through
// Flutterwave's bill-payments API (Nigerian billers). Needs FLW_SECRET_KEY (the v3 secret key) and a funded
// Flutterwave balance, and Flutterwave must allow our server's address. Until then the app shows "opening soon".
import crypto from 'node:crypto';
import { sql } from './db.js';
import { fail, limit, readBody, requireUser } from './core.js';

const q = (req) => new URL(req.url, 'http://x').searchParams;
export const ready = () => !!process.env.FLW_SECRET_KEY;
export const CATEGORIES = [
  { id: 'AIRTIME', name: 'Airtime', icon: 'phone', hint: 'MTN, Airtel, Glo, 9mobile', field: 'Phone number' },
  { id: 'MOBILEDATA', name: 'Data', icon: 'wifi', hint: 'Data bundles', field: 'Phone number' },
  { id: 'POWER', name: 'Electricity', icon: 'bulb', hint: 'Prepaid and postpaid meters', field: 'Meter number' },
  { id: 'CABLEBILLS', name: 'Cable TV', icon: 'tv', hint: 'DStv, GOtv, StarTimes', field: 'Smartcard number' },
  { id: 'INTSERVICE', name: 'Internet', icon: 'globe', hint: 'Broadband and Wi-Fi plans', field: 'Account number' },
  { id: 'UTILITYBILLS', name: 'Water and more', icon: 'droplet', hint: 'Utilities and levies', field: 'Account number' },
  { id: 'EDUCATION', name: 'Education', icon: 'cap', hint: 'Exam and school fees', field: 'Reference' },
  { id: 'INSURANCE', name: 'Insurance', icon: 'shield', hint: 'Cover and renewals', field: 'Policy number' },
];
async function flw(method, path, body) {
  if (!ready()) fail(503, 'Bill payments are opening soon.');
  const r = await fetch(`https://api.flutterwave.com/v3${path}`, {
    method, headers: { Authorization: `Bearer ${process.env.FLW_SECRET_KEY}`, 'content-type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined, signal: AbortSignal.timeout(25000),
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok || j.status === 'error') {
    console.error('flw bills', path.split('?')[0], r.status, j.message || '');
    fail(r.status >= 500 ? 502 : 400, j.message || 'The biller did not answer. Please try again.');
  }
  return j.data;
}
const cat = (id) => CATEGORIES.find((c) => c.id === id) || fail(400, 'Unknown bill type');

/** GET /zl/bills — what can be paid, and whether it is switched on */
export async function list(req) {
  await requireUser(req);
  return { ready: ready(), country: 'Nigeria', categories: CATEGORIES };
}
/** GET /zl/bills/billers?category= */
export async function billers(req) {
  const u = await requireUser(req);
  await limit(`bl:${u.id}`, 120, 3600);
  const c = cat(q(req).get('category'));
  const d = await flw('GET', `/bills/${c.id}/billers?country=NG`);
  return { billers: (d || []).map((b) => ({ code: b.biller_code, name: b.name, label: b.label_name || c.field })).slice(0, 40) };
}
/** GET /zl/bills/items?biller= */
export async function items(req) {
  const u = await requireUser(req);
  await limit(`bi:${u.id}`, 120, 3600);
  const code = String(q(req).get('biller') || '').replace(/[^A-Za-z0-9_-]/g, '').slice(0, 30);
  const d = await flw('GET', `/billers/${code}/items`);
  return { items: (d || []).map((i) => ({ code: i.item_code, name: i.biller_name || i.name, amount: Number(i.amount) || 0, fixed: Number(i.amount) > 0, label: i.label_name || '', fee: Number(i.fee) || 0, min: Number(i.minimum) || 0, max: Number(i.maximum) || 0 })) };
}
/** POST /zl/bills/validate {item, biller, customer} */
export async function validate(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`bv:${u.id}`, 60, 3600);
  const item = String(b.item || '').replace(/[^A-Za-z0-9_-]/g, '').slice(0, 30);
  const biller = String(b.biller || '').replace(/[^A-Za-z0-9_-]/g, '').slice(0, 30);
  const customer = String(b.customer || '').replace(/[^A-Za-z0-9+]/g, '').slice(0, 30);
  const d = await flw('GET', `/bill-items/${item}/validate?code=${biller}&customer=${customer}`);
  return { name: d?.name || '', ok: true };
}
/** POST /zl/bills/quote {category, biller, item, customer, amount} — holds the order until the card payment succeeds */
export async function quote(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`bq:${u.id}`, 30, 3600);
  const c = cat(b.category);
  const amount = Math.round(Number(b.amount) * 100) / 100;
  if (!(amount >= 50 && amount <= 500000)) fail(400, 'Enter an amount between 50 and 500,000 naira');
  const clean = (v, n) => String(v || '').replace(/[^A-Za-z0-9+_-]/g, '').slice(0, n);
  const order = { category: c.id, biller: clean(b.biller, 30), item: clean(b.item, 30), customer: clean(b.customer, 30), label: String(b.label || '').slice(0, 80) };
  if (!order.biller || !order.item || order.customer.length < 6) fail(400, 'Check the details');
  const ref = `ZB${Date.now().toString(36).toUpperCase()}${crypto.randomBytes(2).toString('hex').toUpperCase()}`;
  await sql`insert into zl_bookings (ref, user_id, kind, trip, offer, travellers, phone, amount, currency, status)
    values (${ref}, ${u.id}, 'bill', ${JSON.stringify(order)}, ${JSON.stringify({ name: order.label })}, ${'[]'}, ${order.customer}, ${amount}, 'NGN', 'awaiting_payment')`;
  return { ref, amount, currency: 'NGN' };
}
/** Called once the card payment is confirmed. */
export async function buy(bk) {
  const o = bk.trip;
  try {
    const d = await flw('POST', `/billers/${o.biller}/items/${o.item}/payment`, { country: 'NG', customer_id: o.customer, amount: Number(bk.amount), reference: bk.ref });
    await sql`update zl_bookings set status = 'confirmed', details = ${JSON.stringify(d || {})} where ref = ${bk.ref}`;
    await sql`insert into notifications (user_id, kind, text, data) values (${bk.user_id}, 'bill', ${`Done! Your ${o.label || 'bill'} payment of ₦${bk.amount} went through.`}, ${JSON.stringify({ trip: bk.ref })})`;
  } catch (e) {
    await sql`update zl_bookings set status = 'needs_attention' where ref = ${bk.ref}`;
    await sql`insert into notifications (user_id, kind, text, data) values (${bk.user_id}, 'bill', ${"Your payment is safe, but the biller hasn't confirmed yet. We're on it and will update you here."}, ${JSON.stringify({ trip: bk.ref })})`;
  }
}
