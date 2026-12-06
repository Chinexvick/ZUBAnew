// ZuaLingo: Explore photos (Unsplash), visits ("I've been here"), gifts, ID checks (VoveID),
// Premium by card (Flutterwave v4) and Nuru, the AI that understands Africa.
// Every key stays on the server. Nothing here is ever returned to the phone except results.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { sql } from './db.js';
import { fail, limit, readBody, requireUser, str } from './core.js';
import { llm, geminiCall, geminiHear, wav, NAIJA, GEMINI_TTS, ELEVEN_CODE, ELEVEN_DEFAULT_VOICE, elevenModel } from './ai.js';
import { PLANS } from './handlers.js';
import { travelPrompt, afterPaid } from './travel.js';

const here = path.dirname(fileURLToPath(import.meta.url));
let PLACES = null;
const places = () => (PLACES ??= JSON.parse(fs.readFileSync(path.join(here, '../data/places.json'), 'utf8')));
const q = (req) => new URL(req.url, 'http://x').searchParams;
const postNum = (v) => {
  const m = /^(?:srv:)?(\d{1,15})$/.exec(String(v ?? ''));
  if (!m) fail(400, 'Check the post');
  return Number(m[1]);
};
const premium = (u) => !!u.premium_until && new Date(u.premium_until) > new Date();
async function notify(userId, kind, text, data = {}) {
  await sql`insert into notifications (user_id, kind, text, data) values (${userId}, ${kind}, ${text}, ${JSON.stringify(data)})`;
}
let xfetch = (...a) => fetch(...a);
export function useZuaFetch(f) {
  xfetch = f;
}

// ============================================================ Explore (Unsplash)
const TOPICS = {
  people: ['african people portrait', 'nigeria people', 'kenya people smiling', 'ghana people', 'ethiopia people', 'south africa people', 'senegal people', 'african market'],
  places: ['africa landscape', 'cape town', 'zanzibar', 'marrakech', 'lagos city', 'serengeti', 'victoria falls', 'sahara desert', 'nairobi', 'kilimanjaro'],
  food: ['african food', 'jollof rice', 'nigerian food', 'ethiopian food injera', 'moroccan food', 'suya', 'african street food', 'kenyan food'],
  culture: ['african culture', 'african dance', 'african festival', 'kente cloth', 'maasai', 'african art', 'african drum'],
};
const UTM = 'utm_source=zualingo&utm_medium=referral';

export async function unsplash(pathq) {
  const key = process.env.UNSPLASH_ACCESS_KEY;
  if (!key) fail(503, 'Photos are switched off right now');
  const r = await xfetch(`https://api.unsplash.com${pathq}`, {
    headers: { Authorization: `Client-ID ${key}`, 'Accept-Version': 'v1' },
    signal: AbortSignal.timeout(12000),
  });
  if (!r.ok) {
    console.error('unsplash', r.status);
    fail(502, 'Photos are busy. Pull to try again.');
  }
  return r.json();
}

export function shapePhoto(p, topic) {
  return {
    id: p.id,
    topic,
    w: p.width,
    h: p.height,
    color: p.color,
    blur: p.blur_hash,
    img: p.urls.regular,
    thumb: p.urls.small,
    alt: p.alt_description || p.description || '',
    place: p.location?.name || [p.location?.city, p.location?.country].filter(Boolean).join(', ') || '',
    by: {
      name: p.user?.name || 'Unsplash photographer',
      username: p.user?.username || '',
      photo: p.user?.profile_image?.medium || null,
      link: `https://unsplash.com/@${p.user?.username}?${UTM}`,
    },
    link: `${p.links?.html}?${UTM}`,
    dl: p.links?.download_location || null,
  };
}

/** One page of photos for a topic, cached for 6 hours so the Unsplash limit is never reached. */
async function topicPage(topic, page) {
  const terms = TOPICS[topic];
  const term = terms[page % terms.length];
  const pg = Math.floor(page / terms.length) + 1;
  const key = `${topic}:${page}`;
  const [hit] = await sql`select data from zl_photo_pages where key = ${key} and at > now() - interval '6 hours'`;
  if (hit) return hit.data;
  const j = await unsplash(`/search/photos?query=${encodeURIComponent(term)}&page=${pg}&per_page=12&orientation=landscape&content_filter=high`);
  const photos = (j.results || []).map((p) => shapePhoto(p, topic));
  await sql`insert into zl_photo_pages (key, data) values (${key}, ${JSON.stringify(photos)})
            on conflict (key) do update set data = excluded.data, at = now()`;
  return photos;
}

/** Short description + history for each photo, written once by Gemini and kept. */
async function stories(photos) {
  const ids = photos.map((p) => p.id);
  const have = await sql`select id, story from zl_photo_stories where id = any(${ids}::text[])`;
  const map = Object.fromEntries(have.map((r) => [r.id, r.story]));
  const missing = photos.filter((p) => !map[p.id]);
  if (missing.length && process.env.GEMINI_API_KEY) {
    try {
      const list = missing.map((p, i) => `${i + 1}. [${p.topic}] ${p.alt || 'no caption'}${p.place ? ` — taken in ${p.place}` : ''}`).join('\n');
      const out = await llm(
        `You write captions for ZuaLingo, an app where people discover Africa. For each photo, write:
"title": 2-5 words, "caption": one warm sentence about what we see, "history": 2-4 sentences of real, accurate history or culture behind it (the place, the dish, the clothing or the tradition), and "country" (or "" if unknown).
Never invent facts about the people in the photo. If you are not sure of a fact, speak about the wider tradition instead.
Answer only with JSON: {"items":[{"n":1,"title":"","caption":"","history":"","country":""}]}`,
        [{ role: 'user', content: list }],
        1800,
      );
      for (const it of out.items || []) {
        const p = missing[Number(it.n) - 1];
        if (!p) continue;
        const s = {
          title: String(it.title || '').slice(0, 60),
          caption: String(it.caption || '').slice(0, 240),
          history: String(it.history || '').slice(0, 900),
          country: String(it.country || '').slice(0, 40),
        };
        map[p.id] = s;
        await sql`insert into zl_photo_stories (id, story) values (${p.id}, ${JSON.stringify(s)}) on conflict (id) do nothing`;
      }
    } catch (e) {
      console.error('stories', e?.message);
    }
  }
  return map;
}

export async function social(ids, me) {
  const [likes, mine, cm] = await Promise.all([
    sql`select photo_id, count(*)::int n from zl_photo_likes where photo_id = any(${ids}::text[]) group by photo_id`,
    sql`select photo_id from zl_photo_likes where photo_id = any(${ids}::text[]) and user_id = ${me}`,
    sql`select photo_id, count(*)::int n from zl_photo_comments where photo_id = any(${ids}::text[]) group by photo_id`,
  ]);
  const n = (rows, id) => rows.find((r) => r.photo_id === id)?.n || 0;
  return (id) => ({ likes: n(likes, id), liked: mine.some((r) => r.photo_id === id), comments: n(cm, id) });
}

/** GET /zl/discover?topic=people|places|food|culture|mix&page=0 */
export async function discover(req) {
  const u = await requireUser(req);
  await limit(`disc:${u.id}`, 400, 3600);
  const s = q(req);
  const page = Math.max(0, Math.min(200, Number(s.get('page')) || 0));
  const t = s.get('topic') || 'mix';
  let photos;
  if (t === 'mix') {
    const all = await Promise.all(Object.keys(TOPICS).map((k) => topicPage(k, page).catch(() => [])));
    photos = [];
    for (let i = 0; i < 12; i++) for (const a of all) if (a[i]) photos.push(a[i]);
    photos = photos.slice(0, 16);
  } else if (TOPICS[t]) photos = await topicPage(t, page);
  else fail(400, 'Unknown topic');
  const [st, so] = await Promise.all([stories(photos), social(photos.map((p) => p.id), u.id)]);
  return { photos: photos.map(({ dl, ...p }) => ({ ...p, story: st[p.id] || null, ...so(p.id) })), next: page + 1 };
}

async function photoById(id) {
  if (/^(food|place|video|tribe|moment):[A-Za-z0-9_.-]{2,40}$/.test(String(id || ''))) return { id, dl: null };
  if (!/^[A-Za-z0-9_-]{6,20}$/.test(String(id || ''))) fail(400, 'Check the photo');
  const [r] = await sql`select p from zl_photo_pages, jsonb_array_elements(data) p where p->>'id' = ${id} limit 1`;
  if (!r) fail(404, 'That photo is no longer available');
  return r.p;
}
/** Unsplash asks apps to report when a photo is used (liked, shared, opened full screen). */
async function trackUse(p) {
  if (!p.dl) return;
  const [seen] = await sql`select 1 from zl_photo_uses where id = ${p.id} and at > now() - interval '1 day'`;
  if (seen) return;
  await sql`insert into zl_photo_uses (id) values (${p.id}) on conflict (id) do update set at = now()`;
  try {
    await unsplash(new URL(p.dl).pathname + new URL(p.dl).search);
  } catch {}
}

/** POST /zl/photo/like {photo} — toggles */
export async function photoLike(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`plike:${u.id}`, 600, 86400);
  const p = await photoById(b.photo);
  const del = await sql`delete from zl_photo_likes where photo_id = ${p.id} and user_id = ${u.id} returning 1`;
  if (!del.length) {
    await sql`insert into zl_photo_likes (photo_id, user_id) values (${p.id}, ${u.id}) on conflict do nothing`;
    await trackUse(p);
  }
  const [c] = await sql`select count(*)::int n from zl_photo_likes where photo_id = ${p.id}`;
  return { liked: !del.length, likes: c.n };
}
/** POST /zl/photo/use {photo} — when shared or opened full screen */
export async function photoUse(req) {
  const u = await requireUser(req);
  await limit(`puse:${u.id}`, 300, 86400);
  await trackUse(await photoById((await readBody(req)).photo));
  return { ok: true };
}
/** GET /zl/photo/comments?photo= */
export async function photoComments(req) {
  await requireUser(req);
  const p = await photoById(q(req).get('photo'));
  const rows = await sql`select c.id, c.text, c.created_at, u.username, u.name, u.photo_url from zl_photo_comments c join users u on u.id = c.user_id
    where c.photo_id = ${p.id} order by c.id desc limit 100`;
  return { comments: rows.map((r) => ({ id: String(r.id), t: r.text, at: +new Date(r.created_at), a: r.username, n: r.name, ph: r.photo_url })) };
}
/** POST /zl/photo/comment {photo, text} */
export async function photoComment(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`pcm:${u.id}`, 120, 86400);
  const p = await photoById(b.photo);
  const text = str(b.text, { min: 1, max: 600, name: 'comment' });
  const [c] = await sql`insert into zl_photo_comments (photo_id, user_id, text) values (${p.id}, ${u.id}, ${text}) returning id, created_at`;
  return { id: String(c.id), t: text, at: +new Date(c.created_at), a: u.username, n: u.name };
}

// ============================================================ places, visits and "I've been here"
/** GET /zl/places?q=&country=&cat=&near=lat,lng&n= — light list (no history) */
export async function placeList(req) {
  await requireUser(req);
  const s = q(req);
  const term = (s.get('q') || '').toLowerCase().slice(0, 60);
  const country = s.get('country') || '';
  const cat = s.get('cat') || '';
  let list = places().filter((p) => (!term || p.name.toLowerCase().includes(term) || p.country.toLowerCase().includes(term)) && (!country || p.country === country) && (!cat || p.cat === cat));
  const near = (s.get('near') || '').split(',').map(Number);
  if (near.length === 2 && near.every(Number.isFinite)) {
    const d = (p) => (p.lat - near[0]) ** 2 + ((p.lng - near[1]) * Math.cos((near[0] * Math.PI) / 180)) ** 2;
    list = [...list].sort((a, b) => d(a) - d(b));
  }
  const n = Math.min(Math.max(Number(s.get('n')) || 40, 1), 800);
  const ids = list.slice(0, n).map((p) => p.id);
  const been = await sql`select place_id, count(*)::int n from zl_been where place_id = any(${ids}::text[]) group by place_id`;
  return { places: list.slice(0, n).map(({ history, ...p }) => ({ ...p, been: been.find((x) => x.place_id === p.id)?.n || 0 })) };
}

/** GET /zl/place?id= — one place with history and visitors */
export async function placeOne(req) {
  const u = await requireUser(req);
  const id = q(req).get('id');
  const p = places().find((x) => x.id === id);
  if (!p) fail(404, 'Place not found');
  const [[c], [me], who] = await Promise.all([
    sql`select count(*)::int n from zl_been where place_id = ${id}`,
    sql`select 1 from zl_been where place_id = ${id} and user_id = ${u.id}`,
    sql`select u.username, u.name, u.photo_url from zl_been b join users u on u.id = b.user_id where b.place_id = ${id} order by b.at desc limit 12`,
  ]);
  return { place: p, been: c.n, beenMe: !!me, visitors: who.map((r) => ({ u: r.username, n: r.name, ph: r.photo_url })) };
}

/** POST /zl/been {place?, post?} — toggles "I've been here" on a place or on a visit post */
export async function been(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`been:${u.id}`, 300, 86400);
  let place = b.place ? String(b.place) : null;
  let postOwner = null;
  if (b.post) {
    const [p] = await sql`select id, user_id, place_id from posts where id = ${postNum(b.post)}`;
    if (!p) fail(404, 'That post is no longer available');
    const del = await sql`delete from zl_post_been where post_id = ${p.id} and user_id = ${u.id} returning 1`;
    if (!del.length) {
      await sql`insert into zl_post_been (post_id, user_id) values (${p.id}, ${u.id}) on conflict do nothing`;
      postOwner = p.user_id;
    }
    place = p.place_id;
    const [c] = await sql`select count(*)::int n from zl_post_been where post_id = ${p.id}`;
    if (place && !del.length) await sql`insert into zl_been (place_id, user_id) values (${place}, ${u.id}) on conflict do nothing`;
    if (postOwner && Number(postOwner) !== Number(u.id)) await notify(postOwner, 'social', `${u.name || u.username} has been here too`, { post: `srv:${p.id}`, u: u.username });
    return { been: !del.length, count: c.n };
  }
  if (!place || !places().some((x) => x.id === place)) fail(400, 'Check the place');
  const del = await sql`delete from zl_been where place_id = ${place} and user_id = ${u.id} returning 1`;
  if (!del.length) await sql`insert into zl_been (place_id, user_id) values (${place}, ${u.id}) on conflict do nothing`;
  const [c] = await sql`select count(*)::int n from zl_been where place_id = ${place}`;
  return { been: !del.length, count: c.n };
}

/** GET /zl/post-extras?ids=1,2,3 — been-here and gift totals for visit posts */
export async function postExtras(req) {
  const u = await requireUser(req);
  const ids = String(q(req).get('ids') || '').split(',').map((x) => Number(String(x).replace(/^srv:/, ''))).filter((n) => Number.isInteger(n) && n > 0).slice(0, 60);
  if (!ids.length) return { extras: {} };
  const [b, mine, g] = await Promise.all([
    sql`select post_id, count(*)::int n from zl_post_been where post_id = any(${ids}::bigint[]) group by post_id`,
    sql`select post_id from zl_post_been where post_id = any(${ids}::bigint[]) and user_id = ${u.id}`,
    sql`select post_id, gift, count(*)::int n, sum(points)::int pts from zl_gifts where post_id = any(${ids}::bigint[]) group by post_id, gift`,
  ]);
  const extras = {};
  for (const id of ids) {
    const gifts = g.filter((x) => Number(x.post_id) === id);
    extras[`srv:${id}`] = {
      been: b.find((x) => Number(x.post_id) === id)?.n || 0,
      beenMe: mine.some((x) => Number(x.post_id) === id),
      gifts: Object.fromEntries(gifts.map((x) => [x.gift, x.n])),
      giftPoints: gifts.reduce((a, x) => a + x.pts, 0),
    };
  }
  return { extras };
}

// ============================================================ points and gifts
export const GIFTS = [
  { id: 'rose', name: 'Rose', emoji: '🌹', points: 5 },
  { id: 'kola', name: 'Kola nut', emoji: '🌰', points: 10 },
  { id: 'palmwine', name: 'Palm wine', emoji: '🥥', points: 20 },
  { id: 'jollof', name: 'Jollof', emoji: '🍛', points: 30 },
  { id: 'drum', name: 'Talking drum', emoji: '🪘', points: 50 },
  { id: 'kente', name: 'Kente', emoji: '🧣', points: 100 },
  { id: 'baobab', name: 'Baobab', emoji: '🌳', points: 250 },
  { id: 'lion', name: 'Lion', emoji: '🦁', points: 500 },
  { id: 'crown', name: 'Crown', emoji: '👑', points: 1000 },
];
const WELCOME_POINTS = 50;
const EARN = { lesson: 10, streak: 5, quiz: 5, story: 2 };
const EARN_DAY_CAP = 200;

async function balance(userId) {
  await sql`insert into zl_points (user_id, balance) values (${userId}, ${WELCOME_POINTS}) on conflict do nothing`;
  const [r] = await sql`select balance from zl_points where user_id = ${userId}`;
  return r.balance;
}
/** GET /zl/points */
export async function points(req) {
  const u = await requireUser(req);
  const [today] = await sql`select coalesce(sum(amount),0)::int n from zl_point_log where user_id = ${u.id} and amount > 0 and reason <> 'gift' and at > date_trunc('day', now())`;
  return { balance: await balance(u.id), earnedToday: today.n, dayCap: EARN_DAY_CAP, gifts: GIFTS };
}
/** POST /zl/points/earn {reason} — small server-capped rewards for learning */
export async function earn(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  const amount = EARN[b.reason];
  if (!amount) fail(400, 'Unknown reward');
  await limit(`earn:${u.id}:${b.reason}`, b.reason === 'streak' ? 1 : 40, 86400);
  await balance(u.id);
  const [today] = await sql`select coalesce(sum(amount),0)::int n from zl_point_log where user_id = ${u.id} and amount > 0 and reason <> 'gift' and at > date_trunc('day', now())`;
  const add = Math.max(0, Math.min(amount, EARN_DAY_CAP - today.n));
  if (add) {
    await sql`update zl_points set balance = balance + ${add} where user_id = ${u.id}`;
    await sql`insert into zl_point_log (user_id, amount, reason) values (${u.id}, ${add}, ${b.reason})`;
  }
  return { added: add, balance: await balance(u.id) };
}
/** POST /zl/gift {post, gift} — sends a gift to the author of a real visit post, paid from points */
export async function gift(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`gift:${u.id}`, 100, 86400);
  const g = GIFTS.find((x) => x.id === b.gift);
  if (!g) fail(400, 'Pick a gift');
  const [p] = await sql`select id, user_id, place_id from posts where id = ${postNum(b.post)}`;
  if (!p) fail(404, 'That post is no longer available');
  if (Number(p.user_id) === Number(u.id)) fail(400, "You can't gift your own post");
  await balance(u.id);
  await balance(p.user_id);
  // One statement: the points only move if the sender has enough.
  const moved = await sql`with take as (update zl_points set balance = balance - ${g.points} where user_id = ${u.id} and balance >= ${g.points} returning 1),
    give as (update zl_points set balance = balance + ${g.points} where user_id = ${p.user_id} and exists (select 1 from take) returning 1),
    rec as (insert into zl_gifts (post_id, from_id, to_id, gift, points) select ${p.id}, ${u.id}, ${p.user_id}, ${g.id}, ${g.points} where exists (select 1 from give) returning 1),
    l1 as (insert into zl_point_log (user_id, amount, reason) select ${u.id}, ${-g.points}, 'gift' where exists (select 1 from give)),
    l2 as (insert into zl_point_log (user_id, amount, reason) select ${p.user_id}, ${g.points}, 'gift' where exists (select 1 from give))
    select count(*)::int n from rec`;
  if (!moved[0].n) fail(402, `You need ${g.points} points for a ${g.name}. Learn a lesson to earn more.`);
  await notify(p.user_id, 'gift', `${u.name || u.username} sent you a ${g.name} ${g.emoji}`, { post: `srv:${p.id}`, u: u.username, gift: g.id });
  return { ok: true, balance: await balance(u.id) };
}

// ============================================================ ID check and liveness (VoveID)
const vove = () => (process.env.VOVEID_ENV === 'production'
  ? { api: 'https://api.voveid.com/v2', web: 'https://web.voveid.com', env: 'Production' }
  : { api: 'https://api.voveid.net/v2', web: 'https://web.voveid.net', env: 'Sandbox' });

/** POST /zl/kyc/start — returns the secure VoveID page the app opens for ID + liveness */
export async function kycStart(req) {
  const u = await requireUser(req);
  await limit(`kyc:${u.id}`, 6, 86400);
  const key = process.env.VOVEID_API_KEY;
  const pub = process.env.VOVEID_PUBLIC_KEY;
  if (!key || !pub) fail(503, 'ID checks are not switched on yet. You can skip for now.');
  const [row] = await sql`select ref, status from zl_kyc where user_id = ${u.id}`;
  if (row?.status === 'successful') return { status: 'successful' };
  const ref = row?.ref || `zl-${crypto.randomUUID()}`;
  const [first, ...rest] = String(u.name || '').split(' ');
  const r = await xfetch(`${vove().api}/sessions`, {
    method: 'POST',
    headers: { 'x-api-key': key, 'content-type': 'application/json' },
    body: JSON.stringify({ refId: ref, user: first ? { firstName: first, lastName: rest.join(' ') || first } : undefined }),
    signal: AbortSignal.timeout(15000),
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok || !j.token) {
    console.error('voveid session', r.status);
    fail(502, 'ID check is busy. Please try again or skip for now.');
  }
  await sql`insert into zl_kyc (user_id, ref, status) values (${u.id}, ${ref}, 'open')
            on conflict (user_id) do update set status = 'open', updated_at = now()`;
  const url = new URL('/', vove().web);
  url.searchParams.set('authToken', j.token);
  url.searchParams.set('publicKey', pub);
  url.searchParams.set('environment', vove().env);
  return { url: url.toString(), status: 'open' };
}
/** POST /zl/kyc/check — asks VoveID for the result. Only "successful" counts as verified. */
export async function kycCheck(req) {
  const u = await requireUser(req);
  await limit(`kycc:${u.id}`, 60, 3600);
  const [row] = await sql`select ref, status from zl_kyc where user_id = ${u.id}`;
  if (!row) return { status: 'none' };
  if (row.status === 'successful') return { status: 'successful' };
  const r = await xfetch(`${vove().api}/users/${encodeURIComponent(row.ref)}`, {
    headers: { 'x-api-key': process.env.VOVEID_API_KEY || '' },
    signal: AbortSignal.timeout(15000),
  });
  const j = await r.json().catch(() => ({}));
  const raw = String(j.status || j.data?.status || j.verification?.status || '').toLowerCase();
  const status = raw === 'successful' ? 'successful' : ['suspected', 'failed', 'rejected', 'declined'].includes(raw) ? 'review' : 'pending';
  await sql`update zl_kyc set status = ${status}, updated_at = now() where user_id = ${u.id}`;
  return { status };
}

// ============================================================ Premium by card (Flutterwave v4)
export const flwBase = () => (process.env.FLW_ENV === 'sandbox' ? 'https://developersandbox-api.flutterwave.com' : 'https://f4bexperience.flutterwave.com');
let flwToken = { v: null, exp: 0 };
export async function flwAuth() {
  if (!process.env.FLW_CLIENT_ID || !process.env.FLW_CLIENT_SECRET || !process.env.FLW_ENCRYPTION_KEY) fail(503, 'Card payments are opening soon.');
  if (flwToken.v && flwToken.exp > Date.now() + 30000) return flwToken.v;
  const r = await xfetch('https://idp.flutterwave.com/realms/flutterwave/protocol/openid-connect/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ client_id: process.env.FLW_CLIENT_ID, client_secret: process.env.FLW_CLIENT_SECRET, grant_type: 'client_credentials' }),
    signal: AbortSignal.timeout(12000),
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok || !j.access_token) {
    console.error('flw auth', r.status);
    fail(503, 'Card payments are busy. Please try again.');
  }
  flwToken = { v: j.access_token, exp: Date.now() + (Number(j.expires_in) || 600) * 1000 };
  return flwToken.v;
}
async function flw(method, p, body, idem) {
  const token = await flwAuth();
  const r = await xfetch(`${flwBase()}${p}`, {
    method,
    headers: {
      Authorization: `Bearer ${token}`, 'content-type': 'application/json',
      'X-Trace-Id': crypto.randomUUID(), ...(idem ? { 'X-Idempotency-Key': idem } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
    signal: AbortSignal.timeout(30000),
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok) {
    console.error('flw', p.split('?')[0], r.status, j?.error?.code || j?.message || '');
    fail(r.status >= 500 ? 502 : 400, j?.error?.message || j?.message || 'The card was not accepted. Please check the details.');
  }
  return j.data || j;
}
/** Card fields are encrypted with AES-256-GCM before they leave our server; they are never stored or logged. */
function encCard(value, nonce) {
  const key = Buffer.from(process.env.FLW_ENCRYPTION_KEY, 'base64');
  const c = crypto.createCipheriv('aes-256-gcm', key, Buffer.from(nonce, 'utf8'));
  const out = Buffer.concat([c.update(String(value), 'utf8'), c.final(), c.getAuthTag()]);
  return out.toString('base64');
}
function digits(v, min, max, name) {
  const s = String(v ?? '').replace(/\s+/g, '');
  if (!new RegExp(`^\\d{${min},${max}}$`).test(s)) fail(400, `Check the ${name}`);
  return s;
}
const nextAction = (d) => {
  const a = d.next_action || {};
  if (a.type === 'redirect_url' || a.redirect_url) return { type: 'redirect', url: a.redirect_url?.url || a.redirect_url };
  if (a.type === 'requires_pin') return { type: 'pin' };
  if (a.type === 'requires_otp') return { type: 'otp' };
  if (a.type === 'payment_instruction') return { type: 'note', note: a.payment_instruction?.note || '' };
  return null;
};

/** GET /zl/plans */
export async function plans(req) {
  await requireUser(req);
  return {
    plans: Object.entries(PLANS.premium).map(([id, p]) => ({ id, usd: p.usd, days: p.days, label: p.label })),
    card: !!(process.env.FLW_CLIENT_ID && process.env.FLW_CLIENT_SECRET && process.env.FLW_ENCRYPTION_KEY),
  };
}
/** POST /zl/pay/card {plan, number, month, year, cvv, giftTo?} */
export async function payCard(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`pay:${u.id}`, 12, 3600);
  let plan = PLANS.premium[b.plan];
  let currency = 'USD';
  let booking = null;
  if (b.booking) {
    const [bk] = await sql`select ref, amount, currency from zl_bookings where ref = ${String(b.booking)} and user_id = ${u.id} and status = 'awaiting_payment'`;
    if (!bk) fail(404, 'That booking is no longer waiting for payment');
    booking = bk.ref;
    currency = String(bk.currency).toUpperCase();
    plan = { usd: Number(bk.amount) };
  }
  if (!plan) fail(400, 'Pick a plan');
  let forUser = u.id;
  if (b.giftTo) {
    const [f] = await sql`select id from users where username = ${String(b.giftTo).toLowerCase().replace(/^@/, '')} and email_verified`;
    if (!f) fail(404, 'We could not find that username');
    forUser = f.id;
  }
  const number = digits(b.number, 12, 19, 'card number');
  const month = digits(b.month, 1, 2, 'expiry month').padStart(2, '0');
  const year = digits(b.year, 2, 4, 'expiry year').slice(-2);
  const cvv = digits(b.cvv, 3, 4, 'CVV');
  const nonce = crypto.randomBytes(9).toString('base64url').slice(0, 12);
  const reference = `zl${Date.now()}${crypto.randomBytes(4).toString('hex')}`;
  const [first, ...rest] = String(u.name || u.username).split(' ');
  await sql`insert into zl_payments (reference, user_id, for_user_id, plan, usd, status, currency, booking_ref) values (${reference}, ${u.id}, ${forUser}, ${booking ? 'booking' : b.plan}, ${plan.usd}, 'started', ${currency}, ${booking})`;
  const d = await flw('POST', '/orchestration/direct-charges', {
    amount: plan.usd, currency, reference,
    payment_method: { type: 'card', card: {
      nonce, encrypted_card_number: encCard(number, nonce), encrypted_expiry_month: encCard(month, nonce),
      encrypted_expiry_year: encCard(year, nonce), encrypted_cvv: encCard(cvv, nonce),
    } },
    redirect_url: 'https://zualingo.app/paid',
    customer: { email: u.email, name: { first: first || 'ZuaLingo', last: rest.join(' ') || 'User' } },
  }, reference);
  await sql`update zl_payments set charge_id = ${d.id}, status = ${d.status || 'pending'} where reference = ${reference}`;
  if (d.status === 'succeeded') return { charge: d.id, ...(await settle(reference)) };
  return { charge: d.id, status: 'pending', next: nextAction(d) };
}
/** POST /zl/pay/authorize {charge, pin?|otp?} */
export async function payAuthorize(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`payauth:${u.id}`, 20, 3600);
  const [p] = await sql`select * from zl_payments where charge_id = ${String(b.charge || '')} and user_id = ${u.id}`;
  if (!p) fail(404, 'Payment not found');
  let authorization;
  if (b.pin) {
    const nonce = crypto.randomBytes(9).toString('base64url').slice(0, 12);
    authorization = { type: 'pin', pin: { nonce, encrypted_pin: encCard(digits(b.pin, 4, 6, 'PIN'), nonce) } };
  } else authorization = { type: 'otp', otp: { code: digits(b.otp, 4, 8, 'code') } };
  const d = await flw('PUT', `/charges/${encodeURIComponent(p.charge_id)}`, { authorization }, `${p.reference}-${crypto.randomBytes(3).toString('hex')}`);
  if (d.status === 'succeeded') return settle(p.reference);
  return { status: 'pending', next: nextAction(d) };
}
/** POST /zl/pay/verify {charge} — asks Flutterwave, never trusts the phone */
export async function payVerify(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`payver:${u.id}`, 60, 3600);
  const [p] = await sql`select * from zl_payments where charge_id = ${String(b.charge || '')} and user_id = ${u.id}`;
  if (!p) fail(404, 'Payment not found');
  return settle(p.reference);
}
async function settle(reference) {
  const [p] = await sql`select * from zl_payments where reference = ${reference}`;
  if (p.status === 'paid') return { status: 'paid' };
  const d = await flw('GET', `/charges/${encodeURIComponent(p.charge_id)}`);
  const ok = d.status === 'succeeded' && d.reference === reference && Number(d.amount) >= Number(p.usd) && String(d.currency).toUpperCase() === String(p.currency || 'USD').toUpperCase();
  if (!ok) {
    if (['failed', 'cancelled'].includes(d.status)) await sql`update zl_payments set status = 'failed' where reference = ${reference}`;
    return { status: d.status === 'failed' ? 'failed' : 'pending', next: nextAction(d) };
  }
  // Pay once: only the first caller to flip the row gives Premium.
  const [flip] = await sql`update zl_payments set status = 'paid', paid_at = now() where reference = ${reference} and status <> 'paid' returning *`;
  if (flip && p.booking_ref) {
    await afterPaid(p.booking_ref);
    return { status: 'paid', booking: p.booking_ref };
  }
  if (flip) {
    const days = PLANS.premium[p.plan].days;
    await sql`update users set premium_until = greatest(coalesce(premium_until, now()), now()) + make_interval(days => ${days}) where id = ${p.for_user_id}`;
    await notify(p.user_id, 'payment', `Payment received: ${PLANS.premium[p.plan].label} Premium`, {});
    if (Number(p.for_user_id) !== Number(p.user_id)) await notify(p.for_user_id, 'gift', `You were gifted ${PLANS.premium[p.plan].label} Premium!`, {});
  }
  return { status: 'paid' };
}

// ============================================================ Nuru
export const VOICES = [
  { id: 'amara', name: 'Amara', from: 'Lagos, Nigeria', african: true, gender: 'female', g: 'Kore', accent: 'a warm Nigerian woman from Lagos, with a natural Nigerian English accent and rhythm' },
  { id: 'tunde', name: 'Tunde', from: 'Ibadan, Nigeria', african: true, gender: 'male', g: 'Charon', accent: 'a friendly Yoruba man from Ibadan, Nigeria, with a natural Nigerian accent', naija: { Yoruba: 'babatunde_yo' } },
  { id: 'adaeze', name: 'Adaeze', from: 'Enugu, Nigeria', african: true, gender: 'female', g: 'Leda', accent: 'a cheerful Igbo woman from Enugu, Nigeria, with a natural Nigerian accent', naija: { Igbo: 'adaeze_ig' } },
  { id: 'aisha', name: 'Aisha', from: 'Kano, Nigeria', african: true, gender: 'female', g: 'Aoede', accent: 'a calm Hausa woman from Kano, Nigeria, with a natural northern Nigerian accent', naija: { Hausa: 'aisha_ha' } },
  { id: 'wanjiru', name: 'Wanjiru', from: 'Nairobi, Kenya', african: true, gender: 'female', g: 'Despina', accent: 'a bright Kenyan woman from Nairobi with a natural Kenyan accent' },
  { id: 'kwame', name: 'Kwame', from: 'Kumasi, Ghana', african: true, gender: 'male', g: 'Puck', accent: 'an easy-going Ghanaian man from Kumasi with a natural Ghanaian accent' },
  { id: 'thandi', name: 'Thandi', from: 'Durban, South Africa', african: true, gender: 'female', g: 'Callirrhoe', accent: 'a warm Zulu woman from Durban with a natural South African accent' },
  { id: 'selam', name: 'Selam', from: 'Addis Ababa, Ethiopia', african: true, gender: 'female', g: 'Autonoe', accent: 'a gentle Ethiopian woman from Addis Ababa with a natural Ethiopian accent' },
  { id: 'nova', name: 'Nova', from: 'Neutral', african: false, gender: 'female', g: 'Zephyr', accent: 'a clear, friendly neutral voice' },
  { id: 'james', name: 'James', from: 'London, UK', african: false, gender: 'male', g: 'Iapetus', accent: 'a relaxed British man from London' },
];

async function nuruTts(voice, text, language) {
  // ElevenLabs v4 first: fast (about half a second) and it speaks English plus the African languages it has learned.
  // Languages it does not list (Igbo, Twi...) skip it, because it would mispronounce them.
  const spoken = !language || language === 'English' ? 'en' : ELEVEN_CODE[language];
  if (process.env.ELEVENLABS_API_KEY && spoken) {
    let mine = null;
    try { mine = JSON.parse(process.env.NURU_ELEVEN_VOICES || '{}')[voice.id]; } catch {}
    const vid = mine || ELEVEN_DEFAULT_VOICE[voice.gender === 'male' ? 'male' : 'female'];
    try {
      const r = await xfetch(`https://api.elevenlabs.io/v1/text-to-speech/${encodeURIComponent(vid)}?output_format=mp3_44100_64`, {
        method: 'POST',
        headers: { 'xi-api-key': process.env.ELEVENLABS_API_KEY, 'content-type': 'application/json' },
        body: JSON.stringify({ text, model_id: elevenModel(), language_code: spoken }),
        signal: AbortSignal.timeout(15000),
      });
      if (r.ok) return { audio: Buffer.from(await r.arrayBuffer()).toString('base64'), type: 'audio/mpeg' };
      console.error('nuru eleven failed', r.status);
    } catch {}
  }
  // A native 9jaLingo voice when Nuru speaks Igbo (or Yoruba/Hausa if ElevenLabs is unavailable).
  const nid = voice.naija?.[language];
  if (nid && process.env.NAIJALINGO_API_KEY) {
    try {
      const r = await xfetch('https://api.9jalingo.org/v1/audio/speech', {
        method: 'POST',
        headers: { 'X-API-Key': process.env.NAIJALINGO_API_KEY, 'content-type': 'application/json' },
        body: JSON.stringify({ input: text, voice: nid, language: NAIJA[language].code, response_format: 'mp3' }),
        signal: AbortSignal.timeout(25000),
      });
      if (r.ok) return { audio: Buffer.from(await r.arrayBuffer()).toString('base64'), type: 'audio/mpeg' };
    } catch {}
  }
  const key = process.env.GEMINI_API_KEY;
  if (!key) return null;
  const lang = language && language !== 'English' ? `in ${language}, as a native speaker` : 'in English';
  const body = {
    contents: [{ role: 'user', parts: [{ text: `Say the text between the markers ${lang}, as ${voice.accent}. Sound like a real person chatting with a friend: relaxed, warm, natural pauses, never robotic. Say every word exactly once and add nothing before or after it.\n[[[\n${text}\n]]]` }] }],
    generationConfig: { responseModalities: ['AUDIO'], speechConfig: { voiceConfig: { prebuiltVoiceConfig: { voiceName: voice.g } } } },
  };
  for (const model of GEMINI_TTS()) {
    try {
      const r = await xfetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
        method: 'POST', headers: { 'x-goog-api-key': key, 'content-type': 'application/json' }, body: JSON.stringify(body), signal: AbortSignal.timeout(30000),
      });
      if (!r.ok) continue;
      const j = await r.json();
      const part = (j.candidates?.[0]?.content?.parts || []).find((p) => p.inlineData || p.inline_data);
      const data = part?.inlineData || part?.inline_data;
      if (!data?.data) continue;
      const rate = Number(/rate=(\d+)/.exec(data.mimeType || data.mime_type || '')?.[1]) || 24000;
      const pcm = Buffer.from(data.data, 'base64');
      if (pcm.length / 2 / rate > text.length / 4.5 + 2.5) continue; // said more than was written
      return { audio: wav(pcm, rate).toString('base64'), type: 'audio/wav' };
    } catch {}
  }
  return null;
}

/** Finds places the person is talking about, so Nuru answers from real history instead of guessing. */
function knowledgeFor(text) {
  const t = ` ${text.toLowerCase()} `;
  const hits = [];
  for (const p of places()) {
    const n = p.name.toLowerCase();
    if (n.length > 3 && t.includes(n)) hits.push(p);
    if (hits.length >= 3) break;
  }
  if (!hits.length) {
    const countries = [...new Set(places().map((p) => p.country))].filter((c) => c && t.includes(` ${c.toLowerCase()}`));
    for (const c of countries.slice(0, 1)) hits.push(...places().filter((p) => p.country === c).slice(0, 5).map((p) => ({ ...p, history: '' })));
  }
  return hits.map((p) => `• ${p.name} (${p.country}, ${p.cat}): ${p.about}${p.history ? `. ${p.history.slice(0, 1200)}` : ''}`).join('\n');
}

const EMOTIONS = ['happy', 'excited', 'curious', 'thinking', 'calm', 'proud', 'surprised', 'empathetic', 'laughing', 'wink'];

/** GET /zl/nuru/voices */
export async function nuruVoices(req) {
  await requireUser(req);
  return { voices: VOICES.map(({ g, accent, naija, ...v }) => ({ ...v, native: Object.keys(naija || {}) })) };
}

/** POST /zl/nuru {text?|audio?, history[], language?, voice, speak} */
export async function nuru(req) {
  const u = await requireUser(req);
  const b = await readBody(req, 2_000_000);
  await limit(`nuru:${u.id}`, premium(u) ? 600 : 60, 86400);
  const voice = VOICES.find((v) => v.id === b.voice) || VOICES[0];
  const language = typeof b.language === 'string' && b.language.length <= 30 ? b.language : 'English';
  let heard = typeof b.text === 'string' ? b.text.trim().slice(0, 1200) : '';
  if (!heard && typeof b.audio === 'string' && b.audio.length > 100) heard = await geminiHear(language === 'English' ? 'an African language' : language, b.audio);
  if (!heard) fail(400, 'Say or type something first');
  const history = (Array.isArray(b.history) ? b.history : []).slice(-14).map((m) => ({
    role: m?.role === 'nuru' ? 'assistant' : 'user', content: String(m?.text || '').slice(0, 800) || '…',
  }));
  const travel = b.travel === true || (b.trip && typeof b.trip === 'object');
  const placeName = typeof b.place === 'string' ? b.place.slice(0, 80) : '';
  const known = knowledgeFor([heard, ...history.slice(-2).map((h) => h.content)].join(' '));
  const firstName = String(u.name || '').split(' ')[0] || u.username;
  const system = `You are Nuru, ZuaLingo's AI, "an AI that understands Africa". You are a friendly little plush robot with a glowing green face.
You talk with ${firstName}${u.language ? `, who is learning ${u.language}` : ''}. Your voice is ${voice.name} from ${voice.from}.
Personality: warm, playful, curious, encouraging, proud of Africa without exaggerating. You remember what was said earlier in this chat.
Language: reply in ${language === 'English' ? 'the language the person writes in (English by default). If they write in an African language, answer in it with correct spelling and tone marks' : `${language}, with correct spelling and tone marks, and add a short English meaning after it in brackets only if the person seems to be learning`}.
${b.speak ? 'This is a voice chat: answer in 1-3 short spoken sentences, no lists, no emojis, no markdown.' : 'This is a text chat: answer in up to 5 short sentences; simple markdown bullet points are fine when useful.'}
Facts: about African places, history, food, languages and culture, be accurate. Use the notes below when they fit. If you don't know something, say so honestly and suggest how to find out. Never invent prices, opening hours or visa rules; tell them to check before travelling.
Safety: be kind, don't give medical, legal or financial advice beyond general information.
${known ? `Notes from ZuaLingo's places library:\n${known}\n` : ''}
If the person wants to fly somewhere or book a hotel, switch to travel mode and help them like a friend would.
${travel ? travelPrompt(b.trip, placeName) : ''}
Answer only with JSON: {"reply":"<what you say>","emotion":"<one of ${EMOTIONS.join(', ')}>","suggestions":["<up to 3 short follow-up questions the person might tap>"]${travel ? ',"trip":{},"ready":false' : ',"wantsTravel":false'}}`;
  const out = await llm(system, [...history, { role: 'user', content: heard }], 700);
  const reply = String(out.reply || '').trim().slice(0, 1500);
  if (!reply) fail(502, 'Nuru lost the thread. Please try again.');
  const emotion = EMOTIONS.includes(out.emotion) ? out.emotion : 'happy';
  const suggestions = (Array.isArray(out.suggestions) ? out.suggestions : []).map((s) => String(s).slice(0, 80)).filter(Boolean).slice(0, 3);
  // Speak the first sentence right away; the app fetches the rest while that plays, so the voice starts sooner.
  let audio = null, rest = '';
  if (b.speak) {
    const spoken = reply.replace(/[*_#`>]/g, '');
    const parts = spoken.match(/[^.!?…]+[.!?…]+["')\]]*\s*|[^.!?…]+$/g) || [spoken];
    let first = parts.shift() || spoken;
    while (first.length < 45 && parts.length) first += parts.shift();
    rest = parts.join('').trim();
    audio = await nuruTts(voice, first.trim(), language).catch(() => null);
    if (!audio) rest = '';
  }
  let trip = null;
  if (out.trip && typeof out.trip === 'object') {
    const pick = ['kind', 'from', 'fromCode', 'to', 'toCode', 'depart', 'return', 'adults', 'children', 'infants', 'cabin', 'city', 'checkin', 'checkout', 'guests', 'rooms'];
    trip = Object.fromEntries(pick.filter((k) => out.trip[k] !== undefined && out.trip[k] !== '').map((k) => [k, typeof out.trip[k] === 'string' ? out.trip[k].slice(0, 60) : out.trip[k]]));
  }
  return {
    heard, reply, emotion, suggestions, audio: audio?.audio || null, audioType: audio?.type || null, rest,
    trip, ready: !!(trip && out.ready === true), wantsTravel: !travel && out.wantsTravel === true,
  };
}

/** POST /zl/nuru/say {text, voice, language} — speaks exactly this text (used for the rest of a reply and for lessons) */
export async function nuruSay(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`nsay:${u.id}`, premium(u) ? 1500 : 300, 86400);
  const voice = VOICES.find((v) => v.id === b.voice) || VOICES[0];
  const text = String(b.text || '').replace(/[*_#`>]/g, '').trim().slice(0, 900);
  if (!text) fail(400, 'Nothing to say');
  const language = typeof b.language === 'string' && b.language.length <= 30 ? b.language : 'English';
  const a = await nuruTts(voice, text, language);
  if (!a) fail(503, 'The voice is busy. Please try again.');
  return a;
}

/** POST /zl/nuru/preview {voice} — a short hello in that voice (cached) */
export async function nuruPreview(req) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`nprev:${u.id}`, 40, 86400);
  const voice = VOICES.find((v) => v.id === b.voice);
  if (!voice) fail(400, 'Pick a voice');
  const key = `nuru-preview:${voice.id}:v1`;
  const [hit] = await sql`select audio from tts_cache where key = ${key}`;
  if (hit) return { audio: hit.audio, type: hit.audio.startsWith('UklG') ? 'audio/wav' : 'audio/mpeg' };
  const a = await nuruTts(voice, `Hi! I'm Nuru, and this is how I sound as ${voice.name}. Where in Africa should we go today?`, 'English');
  if (!a) fail(503, 'Voices are busy. Please try again in a minute.');
  await sql`insert into tts_cache (key, audio) values (${key}, ${a.audio}) on conflict (key) do nothing`;
  return a;
}

/** GET /zl/home — one call for the Home screen */
export async function home(req) {
  const u = await requireUser(req);
  const day = Math.floor(Date.now() / 86400000);
  const all = places().filter((p) => p.photo);
  const pick = (n, seed) => Array.from({ length: n }, (_, i) => all[(seed * 7919 + i * 104729) % all.length]);
  const featured = pick(6, day).map(({ history, ...p }) => ({ ...p, teaser: history.split('. ').slice(0, 2).join('. ') }));
  const visits = await sql`select p.id, p.text, p.images, p.place_id, p.created_at, u.username, u.name, u.photo_url,
      (select count(*)::int from zl_post_been b where b.post_id = p.id) been,
      (select count(*)::int from post_reactions r where r.post_id = p.id) likes
    from posts p join users u on u.id = p.user_id
    where p.place_id is not null and p.group_id is null and jsonb_array_length(p.images) > 0
      and not exists (select 1 from blocks b where (b.user_id = ${u.id} and b.blocked_id = p.user_id) or (b.user_id = p.user_id and b.blocked_id = ${u.id}))
    order by p.id desc limit 8`;
  const pl = Object.fromEntries(places().map((p) => [p.id, p]));
  const [pts] = await Promise.all([balance(u.id)]);
  const [streak] = await sql`select count(distinct date_trunc('day', at))::int n from zl_point_log where user_id = ${u.id} and reason in ('lesson','quiz') and at > now() - interval '30 days'`;
  return {
    featured,
    visits: visits.map((v) => ({
      id: `srv:${v.id}`, text: v.text, images: v.images, place: pl[v.place_id] ? { id: v.place_id, name: pl[v.place_id].name, country: pl[v.place_id].country } : null,
      at: +new Date(v.created_at), u: v.username, n: v.name, ph: v.photo_url, been: v.been, likes: v.likes,
    })),
    points: pts,
    activeDays: streak.n,
    premium: premium(u),
  };
}
