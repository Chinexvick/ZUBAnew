import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import crypto from 'node:crypto';
import EmbeddedPostgres from 'embedded-postgres';
import pg from 'pg';
import { useDb } from '../lib/db.js';
import { useMailer } from '../lib/mail.js';
import { useZuaFetch } from '../lib/zua.js';
import { useTravelProvider } from '../lib/travel.js';
import handler from '../api/index.js';

process.env.JWT_SECRET = 'j'.repeat(48);
process.env.OTP_PEPPER = 'p'.repeat(48);
process.env.UNSPLASH_ACCESS_KEY = 'unsplash-test';
process.env.GEMINI_API_KEY = 'gem-test';
process.env.AI_PROVIDER = 'gemini';
process.env.VOVEID_API_KEY = 'vove-test';
process.env.VOVEID_PUBLIC_KEY = 'vove-pub';
process.env.FLW_CLIENT_ID = 'id';
process.env.FLW_CLIENT_SECRET = 'secret';
const ENC = crypto.randomBytes(32);
process.env.FLW_ENCRYPTION_KEY = ENC.toString('base64');

const db = new EmbeddedPostgres({ databaseDir: '/tmp/zl-pg-' + process.pid, user: 'u', password: 'p', port: 54339, persistent: false });
let pool;
const mails = [];
const seen = [];
const charges = {};
const json = (o, status = 200) => ({ ok: status < 400, status, json: async () => o, arrayBuffer: async () => new ArrayBuffer(8) });
const dec = (b64, nonce) => {
  const buf = Buffer.from(b64, 'base64');
  const d = crypto.createDecipheriv('aes-256-gcm', ENC, Buffer.from(nonce, 'utf8'));
  d.setAuthTag(buf.subarray(-16));
  return Buffer.concat([d.update(buf.subarray(0, -16)), d.final()]).toString();
};
const geminiJson = (o) => json({ candidates: [{ content: { parts: [{ text: JSON.stringify(o) }] } }] });
const fake = async (url, opt = {}) => {
  const u = String(url);
  seen.push(u);
  if (u.startsWith('https://api.unsplash.com/search')) {
    return json({ results: Array.from({ length: 3 }, (_, i) => ({ id: `ph${u.length}x${i}`, width: 800, height: 1200, color: '#333', urls: { regular: 'https://img/r', small: 'https://img/s' }, alt_description: 'woman in market', location: { name: 'Lagos, Nigeria' }, user: { name: 'Ada Photo', username: 'ada', profile_image: { medium: 'https://img/p' } }, links: { html: 'https://unsplash.com/photos/x', download_location: 'https://api.unsplash.com/photos/x/download?ixid=1' } })) });
  }
  if (u.startsWith('https://api.unsplash.com/photos')) return json({ url: 'x' });
  if (u.startsWith('https://api.voveid.net/v2/sessions')) {
    const b = JSON.parse(opt.body);
    assert.equal(opt.headers['x-api-key'], 'vove-test');
    assert.match(b.refId, /^zl-/);
    return json({ success: true, token: 'tok123' });
  }
  if (u.startsWith('https://api.voveid.net/v2/users/')) return json({ status: 'successful' });
  if (u.startsWith('https://idp.flutterwave.com')) return json({ access_token: 'at', expires_in: 600 });
  if (u.includes('/orchestration/direct-charges')) {
    const b = JSON.parse(opt.body);
    const c = b.payment_method.card;
    assert.equal(dec(c.encrypted_card_number, c.nonce), '5531886652142950', 'card is encrypted the Flutterwave way');
    assert.equal(dec(c.encrypted_cvv, c.nonce), '564');
    assert.ok(!opt.body.includes('5531886652142950'), 'raw card number never sent');
    charges.n = (charges.n || 0) + 1;
    charges.c1 = { id: `chg_${charges.n}`, status: 'pending', amount: b.amount, currency: b.currency, reference: b.reference, next_action: { type: 'requires_pin' } };
    return json({ status: 'success', data: charges.c1 });
  }
  if (/\/charges\/chg_/.test(u) && opt.method === 'PUT') {
    const b = JSON.parse(opt.body);
    assert.equal(dec(b.authorization.pin.encrypted_pin, b.authorization.pin.nonce), '3310');
    charges.c1 = { ...charges.c1, status: 'pending', next_action: { type: 'requires_otp' } };
    return json({ data: charges.c1 });
  }
  if (/\/charges\/chg_/.test(u)) return json({ data: charges.c1 });
  if (u.includes('generativelanguage')) {
    const body = JSON.parse(opt.body);
    if (body.generationConfig?.responseModalities) return json({}, 503);
    const sys = body.systemInstruction?.parts?.[0]?.text || '';
    if (sys.includes('captions')) return geminiJson({ items: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map((n) => ({ n, title: 'Market day', caption: 'A busy market.', history: 'Markets are old.', country: 'Nigeria' })) });
    if (sys.includes('TRAVEL MODE')) return geminiJson({ reply: 'Lagos to Nairobi on 2027-01-15, just you? 😍', emotion: 'excited', suggestions: ['Yes!'], trip: { kind: 'flight', from: 'Lagos', fromCode: 'LOS', to: 'Nairobi', toCode: 'NBO', depart: '2027-01-15', adults: 1, junk: 'x' }, ready: true });
    if (sys.includes('You are Nuru')) {
      assert.match(sys, /Victoria Falls/, 'Nuru gets real place notes');
      return geminiJson({ reply: 'Victoria Falls is called Mosi-oa-Tunya, the smoke that thunders!', emotion: 'excited', suggestions: ['How do I get there?'] });
    }
  }
  throw new Error('unexpected fetch ' + u);
};
useZuaFetch(fake);
globalThis.fetch = fake;

async function call(method, path, body, token) {
  const req = { method, url: path, headers: { 'x-real-ip': '9.9.9.' + Math.floor(Math.random() * 200), ...(token ? { authorization: `Bearer ${token}` } : {}) }, body: body ?? {} };
  let status, out;
  const res = { setHeader() {}, set statusCode(s) { status = s; }, end(b) { out = JSON.parse(b); } };
  await handler(req, res);
  return { ...out, http: status };
}
const code = (to) => mails.filter((m) => m.to === to).at(-1)?.text.match(/\d{6}/)?.[0];
async function user(name) {
  await call('POST', '/auth/signup', { email: `${name}@ex.com`, password: 'secret123', username: name, name: `${name} Tester` });
  const v = await call('POST', '/auth/verify', { email: `${name}@ex.com`, code: code(`${name}@ex.com`) });
  return v.tokens.access;
}

test.before(async () => {
  await db.initialise();
  await db.start();
  await db.createDatabase('zl');
  pool = new pg.Pool({ host: 'localhost', port: 54339, user: 'u', password: 'p', database: 'zl' });
  await pool.query(fs.readFileSync(new URL('../sql/schema.sql', import.meta.url), 'utf8'));
  await pool.query(fs.readFileSync(new URL('../sql/zualingo.sql', import.meta.url), 'utf8'));
  await pool.query(fs.readFileSync(new URL('../sql/zualingo.sql', import.meta.url), 'utf8')); // re-runnable
  useDb(async (strings, ...values) => {
    let text = strings[0];
    values.forEach((v, i) => (text += `$${i + 1}` + strings[i + 1]));
    return (await pool.query(text, values)).rows;
  });
  useMailer(async (m) => mails.push(m));
});
test.after(async () => {
  await pool.end();
  await db.stop();
});

let A, B, post;
test('explore photos credit the photographer, carry history, and are cached', async () => {
  A = await user('ama');
  B = await user('bayo');
  assert.equal((await call('GET', '/zl/discover?topic=people')).http, 401);
  const r = await call('GET', '/zl/discover?topic=people&page=0', null, A);
  assert.equal(r.http, 200);
  const p = r.photos[0];
  assert.equal(p.by.name, 'Ada Photo');
  assert.match(p.by.link, /utm_source=zualingo/);
  assert.equal(p.story.title, 'Market day');
  assert.equal(p.dl, undefined, 'download link stays on the server');
  const n = seen.filter((u) => u.includes('unsplash.com/search')).length;
  await call('GET', '/zl/discover?topic=people&page=0', null, B);
  assert.equal(seen.filter((u) => u.includes('unsplash.com/search')).length, n, 'second load is cached');
  const like = await call('POST', '/zl/photo/like', { photo: p.id }, B);
  assert.deepEqual([like.liked, like.likes], [true, 1]);
  assert.ok(seen.some((u) => u.includes('/photos/x/download')), 'Unsplash download is tracked on use');
  const c = await call('POST', '/zl/photo/comment', { photo: p.id, text: 'Beautiful!' }, A);
  assert.equal(c.http, 200);
  assert.equal((await call('GET', `/zl/photo/comments?photo=${p.id}`, null, B)).comments[0].t, 'Beautiful!');
  const mix = await call('GET', '/zl/discover?topic=mix', null, A);
  assert.ok(mix.photos.length > 3);
});

test('places, been-here and visit posts with gifts paid from points', async () => {
  const list = await call('GET', '/zl/places?q=victoria&n=5', null, A);
  assert.ok(list.places.length >= 1);
  assert.equal(list.places[0].history, undefined, 'list stays light');
  const one = await call('GET', `/zl/place?id=${list.places[0].id}`, null, A);
  assert.ok(one.place.history.length > 50);
  const b = await call('POST', '/zl/been', { place: list.places[0].id }, A);
  if (b.been === undefined) console.log('BEEN', b);
  assert.deepEqual([b.been, b.count], [true, 1]);
  const pr = await call('POST', '/posts', { text: 'I made it!', images: [], place: list.places[0].id }, A);
  post = pr.post?.id || pr.posts?.[0]?.id;
  assert.ok(post, JSON.stringify(pr).slice(0, 200));
  const bh = await call('POST', '/zl/been', { post }, B);
  assert.deepEqual([bh.been, bh.count], [true, 1]);
  const pts = await call('GET', '/zl/points', null, B);
  assert.equal(pts.balance, 50);
  assert.equal((await call('POST', '/zl/gift', { post, gift: 'lion' }, B)).http, 402, 'not enough points');
  const g = await call('POST', '/zl/gift', { post, gift: 'drum' }, B);
  assert.equal(g.balance, 0);
  assert.equal((await call('POST', '/zl/gift', { post, gift: 'rose' }, B)).http, 402);
  assert.equal((await call('GET', '/zl/points', null, A)).balance, 100);
  assert.equal((await call('POST', '/zl/gift', { post, gift: 'rose' }, A)).http, 400, 'no self gifts');
  const ex = await call('GET', `/zl/post-extras?ids=${encodeURIComponent(post)}`, null, A);
  assert.deepEqual(ex.extras[post].gifts, { drum: 1 });
  assert.equal(ex.extras[post].been, 1);
  const e1 = await call('POST', '/zl/points/earn', { reason: 'lesson' }, B);
  assert.equal(e1.added, 10);
  assert.equal((await call('POST', '/zl/points/earn', { reason: 'hack' }, B)).http, 400);
  const h = await call('GET', '/zl/home', null, A);
  assert.equal(h.featured.length, 6);
});

test('ID check opens VoveID and only "successful" verifies', async () => {
  const s = await call('POST', '/zl/kyc/start', {}, A);
  assert.match(s.url, /^https:\/\/web\.voveid\.net\/\?authToken=tok123&publicKey=vove-pub&environment=Sandbox$/);
  assert.ok(!JSON.stringify(s).includes('vove-test'), 'private key never returned');
  assert.equal((await call('POST', '/zl/kyc/check', {}, A)).status, 'successful');
});

test('Premium by card: encrypted card, PIN, OTP, and Premium only after Flutterwave confirms', async () => {
  const plans = await call('GET', '/zl/plans', null, A);
  assert.deepEqual(plans.plans.map((p) => p.usd), [4, 16, 30]);
  const c = await call('POST', '/zl/pay/card', { plan: 'month', number: '5531 8866 5214 2950', month: '9', year: '2032', cvv: '564' }, A);
  assert.equal(c.next.type, 'pin');
  const p1 = await call('POST', '/zl/pay/authorize', { charge: c.charge, pin: '3310' }, A);
  assert.equal(p1.next.type, 'otp');
  assert.equal((await call('POST', '/zl/pay/verify', { charge: c.charge }, B)).http, 404, 'other users cannot touch it');
  assert.equal((await call('POST', '/zl/pay/verify', { charge: c.charge }, A)).status, 'pending');
  assert.equal((await call('GET', '/me', null, A)).user.premium, false);
  charges.c1 = { ...charges.c1, status: 'succeeded', amount: 1 };
  assert.equal((await call('POST', '/zl/pay/verify', { charge: c.charge }, A)).status, 'pending', 'wrong amount is refused');
  charges.c1 = { ...charges.c1, amount: 4 };
  assert.equal((await call('POST', '/zl/pay/verify', { charge: c.charge }, A)).status, 'paid');
  assert.equal((await call('POST', '/zl/pay/verify', { charge: c.charge }, A)).status, 'paid');
  const me = await call('GET', '/me', null, A);
  assert.equal(me.user.premium, true);
  const days = (new Date(me.user.premiumUntil) - Date.now()) / 86400000;
  assert.ok(days > 29 && days < 31, 'paid once, not twice');
});

test('Nuru answers with real place notes, an emotion and suggestions', async () => {
  const v = await call('GET', '/zl/nuru/voices', null, A);
  assert.ok(v.voices.filter((x) => x.african).length >= 8);
  assert.equal(v.voices[0].accent, undefined);
  const r = await call('POST', '/zl/nuru', { text: 'Tell me about Victoria Falls', voice: 'wanjiru', speak: false }, A);
  assert.equal(r.http, 200);
  assert.equal(r.emotion, 'excited');
  assert.match(r.reply, /Mosi-oa-Tunya/);
  assert.equal(r.suggestions.length, 1);
  const s = await call('POST', '/zl/nuru', { text: 'Tell me about Victoria Falls', voice: 'wanjiru', speak: true }, A);
  assert.equal(s.audio, null, 'text still arrives when voices are busy');
});

test('travel: Nuru gathers the trip, search waits for the provider, then book, pay, email, track', async () => {
  const t = await call('POST', '/zl/nuru', { text: 'I want to fly to Nairobi', voice: 'amara', travel: true, trip: {} }, A);
  assert.equal(t.ready, true);
  assert.equal(t.trip.toCode, 'NBO');
  assert.equal(t.trip.junk, undefined);
  const trip = { ...t.trip, depart: new Date(Date.now() + 20 * 86400000).toISOString().slice(0, 10) };
  const nr = await call('POST', '/zl/travel/flights', { trip }, A);
  assert.equal(nr.ready, false, 'no provider yet: no fake flights');
  assert.equal((await call('GET', '/zl/trips', null, A)).saved.length, 1);
  assert.equal((await call('POST', '/zl/travel/flights', { trip: { ...trip, depart: '2001-01-01' } }, A)).http, 400);
  process.env.TRAVEL_API_KEY = 'x';
  let booked = 0;
  useTravelProvider({
    searchFlights: async () => [{ id: 'o1', airline: 'Kenya Airways', flightNo: 'KQ533', depart: trip.depart + 'T08:10', arrive: trip.depart + 'T14:20', price: 412, currency: 'USD' }],
    quote: async () => ({ price: 412, currency: 'USD' }),
    book: async () => { booked++; return { pnr: 'ABC123' }; },
    status: async () => ({ status: 'delayed', departEst: '09:30' }),
  });
  const r = await call('POST', '/zl/travel/flights', { trip }, A);
  assert.equal(r.offers[0].flightNo, 'KQ533');
  assert.equal((await call('POST', '/zl/travel/hold', { set: r.set, offer: 'o1', travellers: [], phone: '+2348012345678' }, A)).http, 400);
  const h = await call('POST', '/zl/travel/hold', { set: r.set, offer: 'o1', travellers: [{ first: 'Ama', last: 'Tester', dob: '1995-04-02', gender: 'f' }], phone: '+2348012345678' }, A);
  assert.equal(h.amount, 412);
  assert.equal((await call('POST', '/zl/travel/hold', { set: r.set, offer: 'o1', travellers: [{ first: 'X', last: 'Y', dob: '1995-04-02' }], phone: '+2348012345678' }, B)).http, 410, "others can't use your results");
  const c = await call('POST', '/zl/pay/card', { booking: h.ref, number: '5531886652142950', month: '09', year: '32', cvv: '564' }, A);
  charges.c1 = { ...charges.c1, status: 'succeeded', amount: 412 };
  const v = await call('POST', '/zl/pay/verify', { charge: c.charge }, A);
  assert.equal(v.booking, h.ref);
  await call('POST', '/zl/pay/verify', { charge: c.charge }, A);
  assert.equal(booked, 1, 'booked exactly once');
  const mail = mails.at(-1);
  assert.match(mail.subject, /ABC123/);
  assert.match(mail.html, /Kenya Airways/);
  const tr = await call('GET', `/zl/trip?ref=${h.ref}`, null, A);
  assert.equal(tr.booking.status, 'confirmed');
  assert.equal(tr.booking.live.status, 'delayed');
  const notes = await call('GET', '/notifications', null, A);
  assert.ok(notes.notifications.some((n) => /delayed/.test(n.text)), 'Nuru tells them about the delay');
  delete process.env.TRAVEL_API_KEY;
});
