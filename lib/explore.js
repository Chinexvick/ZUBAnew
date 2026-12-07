// ZuaLingo Explore: places, food, tribes and videos, each with a photo that is really OF the thing
// (Unsplash, matched by name) and a story written for ZuaLingo. Nothing here copies Wikipedia.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { sql } from './db.js';
import { fail, limit, readBody, requireUser } from './core.js';
import { llm } from './ai.js';
import { unsplash, shapePhoto, social, flwAuth, flwBase } from './zua.js';

const here = path.dirname(fileURLToPath(import.meta.url));
let PLACES = null;
const places = () => (PLACES ??= JSON.parse(fs.readFileSync(path.join(here, '../data/places.json'), 'utf8')));
const q = (req) => new URL(req.url, 'http://x').searchParams;
const enc = encodeURIComponent;
const j = (v) => (v == null ? null : JSON.stringify(v));

const VOICE = `You write for ZuaLingo, an app that helps people experience Africa. Voice: warm, proud, plain-spoken, like a friend who has been there. Short sentences. Concrete detail over adjectives. Never use the words tapestry, vibrant, nestled, bustling, rich heritage, hidden gem or melting pot. Never copy any source word for word. Only state facts you are sure of; if you are unsure of a detail, speak about the wider tradition instead and never invent dates, numbers or names.`;

// ---------------------------------------------------------------- photo matching
const GENERIC = new Set(['the', 'of', 'and', 'de', 'la', 'el', 'al', 'national', 'park', 'reserve', 'city', 'town', 'island', 'islands', 'mount', 'lake', 'river', 'old', 'new', 'saint', 'st', 'site', 'ruins', 'fort']);
const norm = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/[^a-z0-9 ]+/g, ' ').replace(/\s+/g, ' ').trim();
const sig = (name) => norm(name).split(' ').filter((t) => t.length >= 3 && !GENERIC.has(t));

function scorePhoto(r, name, country, kind) {
  const hay = norm([r.alt_description, r.description, r.location?.name, r.location?.city, r.location?.country, ...(r.tags || []).map((t) => t.title)].join(' '));
  const toks = sig(name);
  if (!toks.length) return -1;
  const hit = toks.filter((t) => hay.includes(t)).length / toks.length;
  if (hit < (toks.length === 1 ? 1 : 0.6)) return -1;
  let s = hit * 10;
  if (country && hay.includes(norm(country))) s += 3;
  if (kind === 'food' && /(food|dish|meal|soup|rice|stew|plate|cook|eat|bowl|snack|bread|meat|grill|drink)/.test(hay)) s += 2;
  s += Math.min(2, Math.log10(Math.max(1, r.likes || 1)));
  return s;
}

/** Looks for a photo that really shows this thing. Returns shaped photo or null (never a random one). */
async function findPhoto(terms, name, country, kind) {
  let best = null;
  for (const term of terms) {
    let j;
    try {
      j = await unsplash(`/search/photos?query=${enc(term)}&per_page=14&orientation=landscape&content_filter=high`);
    } catch (e) {
      if (/busy/i.test(e?.message || '')) throw e;
      continue;
    }
    for (const r of j.results || []) {
      if ((r.width || 0) < 1800) continue;
      const sc = scorePhoto(r, name, country, kind);
      if (sc >= 0 && (!best || sc > best.sc)) best = { sc, r };
    }
    if (best && best.sc >= 11) break;
  }
  if (!best) return null;
  const p = shapePhoto(best.r, kind);
  // Unsplash asks apps to count a photo when it is chosen for display
  if (p.dl) unsplash(new URL(p.dl).pathname + new URL(p.dl).search).catch(() => {});
  const raw = best.r.urls?.raw || '';
  return {
    id: p.id, img: raw ? `${raw}&w=1600&q=80&fm=jpg&fit=max` : p.img, thumb: raw ? `${raw}&w=640&q=75&fm=jpg&fit=crop&h=420` : p.thumb,
    color: p.color, blur: p.blur, w: p.w, h: p.h, by: p.by.name, alt: p.alt,
  };
}

async function gen(prompt, user, max = 1400) {
  if (!process.env.ANTHROPIC_API_KEY) return null;
  try {
    return await llm(`${VOICE}\n${prompt}`, [{ role: 'user', content: user }], max);
  } catch (e) {
    console.error('explore gen', e?.message);
    return null;
  }
}

const cleanList = (a, n, m) => (Array.isArray(a) ? a.map((x) => String(x || '').trim().slice(0, m)).filter(Boolean).slice(0, n) : []);
function cleanStory(o, kind) {
  if (!o || typeof o !== 'object') return null;
  const s = {
    teaser: String(o.teaser || '').slice(0, 140),
    story: String(o.story || '').slice(0, 1800),
    facts: cleanList(o.facts, 4, 160),
  };
  if (!s.story) return null;
  if (kind === 'food') {
    s.ingredients = cleanList(o.ingredients, 14, 80);
    s.steps = cleanList(o.steps, 9, 260);
    s.tips = cleanList(o.tips, 3, 200);
    s.where = String(o.where || '').slice(0, 220);
  } else if (kind === 'place') {
    s.bestTime = String(o.bestTime || '').slice(0, 120);
    s.people = String(o.people || '').slice(0, 120);
  } else if (kind === 'tribe') {
    s.languages = String(o.languages || '').slice(0, 160);
    s.greeting = String(o.greeting || '').slice(0, 120);
    s.known = cleanList(o.known, 4, 120);
  }
  return s;
}

async function placeStory(pl) {
  const o = await gen(
    `Write about one African place for travellers. Answer only with JSON: {"teaser":"one sentence under 110 characters that makes someone want to go","story":"three short paragraphs separated by \\n\\n, about 150 words in total: what it is, why it matters in the history or life of the people, and what a visitor feels or does there","facts":["three short true facts"],"bestTime":"best months to visit, or empty if unsure","people":"the people or tribe most linked to it, or empty if unsure"}`,
    `${pl.name}, ${pl.country}. Type: ${pl.cat}. Short note: ${pl.about || ''}`,
  );
  return cleanStory(o, 'place');
}
async function foodStory(f) {
  const o = await gen(
    `Write about one African dish. Answer only with JSON: {"teaser":"one sentence under 110 characters","story":"three short paragraphs separated by \\n\\n, about 160 words: where the dish comes from and the people who made it, what it means at the table (who eats it and when), and how it tastes","facts":["three short true facts"],"where":"where in Africa you will find it and in what form","ingredients":["ingredient with a rough amount"],"steps":["6 to 8 clear steps, each one or two sentences, in order"],"tips":["two short cooking tips"]}`,
    `${f.name}. Country: ${f.country}. People linked to it: ${f.people}. Kind: ${f.kind}.`,
    2200,
  );
  return cleanStory(o, 'food');
}
async function tribeStory(t) {
  const o = await gen(
    `Write about one African people (a tribe or ethnic group), with respect. Answer only with JSON: {"teaser":"one sentence under 110 characters","story":"three short paragraphs separated by \\n\\n, about 160 words: where they live and their long history, what they are known for, and how their culture lives today","facts":["three short true facts"],"languages":"the language and its name","greeting":"one common greeting in their language with its meaning, only if you are sure, else empty","known":["three things the people are known for"]}`,
    `${t.name}. Region: ${t.region}. Countries: ${t.countries}.`,
    2000,
  );
  return cleanStory(o, 'tribe');
}

// ---------------------------------------------------------------- long-form articles and photo galleries
const SECTIONS = {
  place: 'Overview, Where it is and how to get there, History, The people and their traditions, What to see and do, Wildlife or landscape, Food and local flavour, When to go and practical tips, Respect and etiquette',
  food: 'Where it comes from, The people behind it, Ingredients and why they matter, How it is made, Regional and family variations, How it is served and eaten, Occasions and traditions, Cook it at home',
  tribe: 'Who they are, Origins and history, Language and oral tradition, Family, society and leadership, Beliefs and ceremonies, Art, music and dress, Food and daily life, Today and how to meet them respectfully',
};
const secList = (kind) => SECTIONS[kind].split(', ');

/** A long, well-arranged article: intro plus 7 to 9 titled sections of 110 to 200 words each. */
async function longStory(kind, row) {
  const subject = kind === 'place'
    ? `${row.name}, ${row.country}. Type: ${row.cat}. Short note: ${row.about || ''}. Background facts to rely on (rewrite in your own words, do not copy): ${String(row.history || '').slice(0, 2600)}`
    : kind === 'food'
      ? `${row.name}. Country: ${row.country}. People linked to it: ${row.people}. Kind: ${row.kind}.`
      : `${row.name}. Region: ${row.region}. Countries: ${row.countries}.`;
  const extra = kind === 'food'
    ? ', "ingredients":["quantity and ingredient", up to 14], "steps":["clear step", 7 to 10], "tips":["tip", 3], "where":"one line on where it is eaten"'
    : kind === 'place' ? ', "bestTime":"best months to visit and why, one sentence", "people":"who lives around it, one sentence"'
      : ', "languages":"main languages", "greeting":"a common greeting in their language with its meaning", "known":["what they are known for", 4]';
  const o = await gen(
    `Write a long, well-organised feature article for the ZuaLingo Explore tab about one ${kind === 'food' ? 'African dish' : kind === 'place' ? 'African place' : 'African people'}, written with respect and accuracy. Answer only with JSON: {"teaser":"one sentence under 110 characters","intro":"an opening paragraph of about 90 words that pulls the reader in","sections":[{"title":"...","body":"110 to 200 words, two or three short paragraphs separated by \\n\\n"}],"facts":["short true fact", 5]${extra}}. Use exactly these section titles in this order, and skip one only when you truly have nothing sure to say: ${SECTIONS[kind]}. Be specific and concrete: names of rivers, dishes, seasons, kingdoms, languages and practices that you are certain about. Where you are not sure, describe the wider tradition and never invent dates, figures, quotes or names. About 1000 to 1400 words in total.`,
    subject,
    7000,
  );
  if (!o || !Array.isArray(o.sections)) return null;
  const sections = o.sections
    .map((x) => ({ title: String(x.title || '').slice(0, 80), body: String(x.body || '').slice(0, 2400) }))
    .filter((x) => x.title && x.body.length > 60)
    .slice(0, 10);
  if (sections.length < 4) return null;
  const base = cleanStory({ ...o, story: o.intro || sections[0].body }, kind) || { story: o.intro || sections[0].body, facts: [] };
  base.sections = sections;
  base.long = true;
  base.facts = cleanList(o.facts, 6, 200);
  base.story = String(o.intro || base.story).slice(0, 1200);
  base.words = (base.story + sections.map((x) => x.body).join(' ')).split(/\s+/).length;
  return base;
}

/** Unsplash search that also reports how many calls are left this hour. */
async function unsplashSearch(query, per = 30) {
  const key = process.env.UNSPLASH_ACCESS_KEY;
  if (!key) fail(503, 'Photos are switched off right now');
  const r = await fetch(`https://api.unsplash.com/search/photos?query=${enc(query)}&per_page=${per}&orientation=landscape&content_filter=high`, { headers: { Authorization: `Client-ID ${key}`, 'Accept-Version': 'v1' }, signal: AbortSignal.timeout(15000) });
  const left = Number(r.headers.get('x-ratelimit-remaining'));
  if (!r.ok) return { results: [], left: Number.isFinite(left) ? left : 0, status: r.status };
  const d = await r.json();
  return { results: d.results || [], left, status: 200 };
}
const gphoto = (r) => {
  const raw = r.urls?.raw || '';
  return {
    uid: r.id, img: raw ? `${raw}&w=1800&q=82&fm=jpg&fit=max` : r.urls?.regular, thumb: raw ? `${raw}&w=700&q=75&fm=jpg&fit=crop&h=520` : r.urls?.small,
    color: r.color, blur: r.blur_hash, w: r.width, h: r.height, by: r.user?.name || '', byUrl: r.user?.links?.html || '', alt: String(r.alt_description || r.description || '').slice(0, 200),
  };
};

// ---------------------------------------------------------------- tribes (a starter set; stories are written once)
export const TRIBES = [
  ['yoruba', 'Yoruba', 'West Africa', 'Nigeria, Benin, Togo'], ['igbo', 'Igbo', 'West Africa', 'Nigeria'], ['hausa', 'Hausa', 'West Africa and the Sahel', 'Nigeria, Niger'],
  ['fulani', 'Fulani', 'Sahel and West Africa', 'Nigeria, Senegal, Mali, Guinea'], ['akan', 'Akan and Ashanti', 'West Africa', 'Ghana, Ivory Coast'], ['ewe', 'Ewe', 'West Africa', 'Ghana, Togo'],
  ['wolof', 'Wolof', 'West Africa', 'Senegal, Gambia'], ['bambara', 'Bambara', 'West Africa', 'Mali'], ['zulu', 'Zulu', 'Southern Africa', 'South Africa'],
  ['xhosa', 'Xhosa', 'Southern Africa', 'South Africa'], ['shona', 'Shona', 'Southern Africa', 'Zimbabwe'], ['tswana', 'Tswana', 'Southern Africa', 'Botswana, South Africa'],
  ['himba', 'Himba', 'Southern Africa', 'Namibia'], ['maasai', 'Maasai', 'East Africa', 'Kenya, Tanzania'], ['kikuyu', 'Kikuyu', 'East Africa', 'Kenya'],
  ['luo', 'Luo', 'East Africa', 'Kenya, Uganda, Tanzania'], ['baganda', 'Baganda', 'East Africa', 'Uganda'], ['amhara', 'Amhara', 'Horn of Africa', 'Ethiopia'],
  ['oromo', 'Oromo', 'Horn of Africa', 'Ethiopia, Kenya'], ['swahili', 'Swahili', 'East African coast', 'Kenya, Tanzania, Mozambique'], ['amazigh', 'Amazigh (Berber)', 'North Africa', 'Morocco, Algeria, Tunisia, Libya'],
  ['tuareg', 'Tuareg', 'Sahara', 'Niger, Mali, Algeria'], ['dinka', 'Dinka', 'East Africa', 'South Sudan'], ['kongo', 'Kongo', 'Central Africa', 'DR Congo, Angola, Congo'],
];

// ---------------------------------------------------------------- cards
const ytThumb = (yt) => ({ thumb: `https://i.ytimg.com/vi/${yt}/maxresdefault.jpg`, thumbLow: `https://i.ytimg.com/vi/${yt}/mqdefault.jpg` });
const videoCard = (v) => ({ type: 'video', id: v.yt, title: v.title, channel: v.channel, views: Number(v.views), dur: v.dur, cat: v.cat, ref: v.ref, ...ytThumb(v.yt) });
const foodCard = (f, vthumb) => ({ type: 'food', id: f.id, name: f.name, country: f.country, people: f.people, kind: f.kind, photo: f.photo || null, thumb: vthumb ? ytThumb(vthumb) : null, teaser: f.story?.teaser || '' });
const placeCard = (pl, m) => ({ type: 'place', id: pl.id, name: pl.name, country: pl.country, cat: pl.cat, lat: pl.lat, lng: pl.lng, photo: m.photo, teaser: m.story?.teaser || '' });
const tribeCard = (t) => ({ type: 'tribe', id: t.id, name: t.name, region: t.region, countries: t.countries, photo: t.photo || null, teaser: t.story?.teaser || '' });

async function decorate(cards, me) {
  if (!cards.length) return cards;
  const ids = cards.map((c) => `${c.type}:${c.id}`);
  const so = await social(ids, me);
  return cards.map((c) => ({ ...c, ...so(`${c.type}:${c.id}`) }));
}

const dayKey = () => Math.floor(Date.now() / 3600000); // rotates every hour

/** GET /zl/explore — everything for the first page of Explore. Order and picks rotate on every open. */
export async function exploreHome(req) {
  const u = await requireUser(req);
  await limit(`xh:${u.id}`, 300, 3600);
  const rnd = () => sql`random()`;
  const [pl, fd, tr, cook, travel, innov, cult] = await Promise.all([
    sql`select place_id, photo, story from zl_place_meta where state in ('ok','photo') and photo is not null order by random() limit 14`,
    sql`select id, name, country, people, kind, photo, story, (select yt from zl_videos v where v.cat = 'food' and v.ref = f.id order by views desc limit 1) vt from zl_foods f where story is not null order by random() limit 12`,
    sql`select id, name, region, countries, photo, story from zl_tribes where story is not null order by random() limit 10`,
    sql`select * from zl_videos where cat = 'food' order by random() limit 12`,
    sql`select * from zl_videos where cat = 'travel' order by random() limit 12`,
    sql`select * from zl_videos where cat = 'innovation' order by random() limit 12`,
    sql`select * from zl_videos where cat = 'culture' order by random() limit 10`,
  ]);
  const byId = Object.fromEntries(places().map((p) => [p.id, p]));
  const placeCards = pl.filter((m) => byId[m.place_id]).map((m) => placeCard(byId[m.place_id], m));
  const foodCards = fd.map((f) => foodCard(f, f.vt));
  const tribeCards = tr.map(tribeCard);
  // "Today" rotates through places, food and tribes so the first card is never the same twice
  const hero = [...placeCards.slice(0, 3), ...foodCards.slice(0, 2), ...tribeCards.slice(0, 1)].sort(() => Math.random() - 0.5).slice(0, 5);
  const all = await decorate([...hero, ...placeCards, ...foodCards, ...tribeCards], u.id);
  const k = (c) => `${c.type}:${c.id}`;
  const m = Object.fromEntries(all.map((c) => [k(c), c]));
  const pick = (a) => a.map((c) => m[k(c)] || c);
  return {
    hero: pick(hero), places: pick(placeCards), foods: pick(foodCards), tribes: pick(tribeCards),
    videos: { cook: cook.map(videoCard), travel: travel.map(videoCard), innovation: innov.map(videoCard), culture: cult.map(videoCard) },
    tick: dayKey(),
  };
}

/** GET /zl/list?type=place|food|tribe|video&cat=&q=&page= — paged, shuffled per call unless a query is set */
export async function exploreList(req) {
  const u = await requireUser(req);
  await limit(`xl:${u.id}`, 600, 3600);
  const s = q(req);
  const type = s.get('type') || 'place';
  const term = norm(s.get('q') || '').slice(0, 50);
  const cat = (s.get('cat') || '').slice(0, 40);
  const page = Math.max(0, Math.min(60, Number(s.get('page')) || 0));
  const seed = (Number(s.get('seed')) || 1) % 1000;
  const n = 18;
  let cards = [];
  if (type === 'place') {
    const rows = await sql`select place_id, photo, story from zl_place_meta where state in ('ok','photo') and photo is not null`;
    const byId = Object.fromEntries(places().map((p) => [p.id, p]));
    let list = rows.filter((m) => byId[m.place_id]).map((m) => ({ pl: byId[m.place_id], m }));
    if (cat) list = list.filter((x) => x.pl.cat === cat || x.pl.country === cat);
    if (term) list = list.filter((x) => norm(`${x.pl.name} ${x.pl.country} ${x.pl.cat}`).includes(term));
    list = shuffle(list, term ? 0 : seed);
    cards = list.slice(page * n, page * n + n).map((x) => placeCard(x.pl, x.m));
  } else if (type === 'food') {
    const rows = await sql`select id, name, country, people, kind, photo, story, (select yt from zl_videos v where v.cat = 'food' and v.ref = f.id order by views desc limit 1) vt from zl_foods f where story is not null`;
    let list = rows;
    if (cat) list = list.filter((f) => f.country === cat || f.kind === cat);
    if (term) list = list.filter((f) => norm(`${f.name} ${f.country} ${f.people} ${f.kind}`).includes(term));
    list = shuffle(list, term ? 0 : seed);
    cards = list.slice(page * n, page * n + n).map((f) => foodCard(f, f.vt));
  } else if (type === 'tribe') {
    const rows = await sql`select id, name, region, countries, photo, story from zl_tribes where story is not null`;
    let list = rows;
    if (term) list = list.filter((t) => norm(`${t.name} ${t.region} ${t.countries}`).includes(term));
    cards = shuffle(list, term ? 0 : seed).slice(page * n, page * n + n).map(tribeCard);
  } else if (type === 'video') {
    const off = page * 20;
    const rows = cat
      ? await sql`select * from zl_videos where cat = ${cat} and (${term} = '' or lower(title || ' ' || channel || ' ' || ref) like ${'%' + term + '%'}) order by md5(yt || ${String(seed)}) limit 20 offset ${off}`
      : await sql`select * from zl_videos where (${term} = '' or lower(title || ' ' || channel || ' ' || ref) like ${'%' + term + '%'}) order by md5(yt || ${String(seed)}) limit 20 offset ${off}`;
    cards = rows.map(videoCard);
  } else fail(400, 'Unknown list');
  return { items: await decorate(cards, u.id), next: cards.length ? page + 1 : null };
}

function shuffle(a, seed) {
  if (!seed) return a;
  const r = [...a];
  let x = seed * 2654435761 >>> 0;
  for (let i = r.length - 1; i > 0; i--) {
    x = (x * 1664525 + 1013904223) >>> 0;
    const j = x % (i + 1);
    [r[i], r[j]] = [r[j], r[i]];
  }
  return r;
}

/** GET /zl/item?type=place|food|tribe&id= — the full story, with videos for a dish */
export async function exploreItem(req) {
  const u = await requireUser(req);
  const s = q(req);
  const type = s.get('type');
  const id = String(s.get('id') || '').slice(0, 60);
  let card, story, extra = {};
  if (type === 'place') {
    const pl = places().find((p) => p.id === id);
    if (!pl) fail(404, 'Place not found');
    let [m] = await sql`select photo, story, state from zl_place_meta where place_id = ${id}`;
    if (!m) m = { photo: null, story: null, state: 'new' };
    if (m.state === 'photo' || (m.state === 'ok' && !m.story?.long)) {
      // photos came from the gallery seeder, or the story is the old short one: write the long article
      const st = await longStory('place', pl).catch(() => null);
      if (st) { m.story = st; await sql`update zl_place_meta set story = ${j(st)}, state = 'ok' where place_id = ${id}`; m.state = 'ok'; }
    }
    if (m.state !== 'ok' && m.state !== 'none' && m.state !== 'photo') {
      // resolved on demand the first time somebody opens it
      const photo = await findPhoto([`${pl.name} ${pl.country}`, pl.name], pl.name, pl.country, 'place').catch(() => null);
      const st = photo ? (await longStory('place', pl).catch(() => null)) || (await placeStory(pl)) : null;
      m = { photo, story: st, state: photo && st ? 'ok' : 'none' };
      await sql`insert into zl_place_meta (place_id, photo, story, state, tried_at) values (${id}, ${j(m.photo)}, ${j(m.story)}, ${m.state}, now()) on conflict (place_id) do update set photo = excluded.photo, story = excluded.story, state = excluded.state, tried_at = now()`;
    } else if (m.state === 'ok' && !m.story) {
      m.story = await placeStory(pl);
      if (m.story) await sql`update zl_place_meta set story = ${j(m.story)} where place_id = ${id}`;
    }
    card = placeCard(pl, m);
    story = m.story;
    const [c] = await sql`select count(*)::int n from zl_been where place_id = ${id}`;
    extra = { been: c.n, about: pl.about || '' };
    const cc = await sql`select * from zl_videos where cat = 'travel' and lower(ref) = ${norm(pl.country)} order by views desc limit 6`;
    extra.videos = cc.map(videoCard);
  } else if (type === 'food') {
    let [f] = await sql`select id, name, country, people, kind, photo, story from zl_foods where id = ${id}`;
    if (!f) fail(404, 'Dish not found');
    if (!f.story?.long) {
      f.story = (await longStory('food', f).catch(() => null)) || f.story || (await foodStory(f));
      if (f.story) await sql`update zl_foods set story = ${j(f.story)} where id = ${id}`;
    }
    const vids = await sql`select * from zl_videos where cat = 'food' and ref = ${id} order by views desc limit 8`;
    card = foodCard(f, vids[0]?.yt);
    story = f.story;
    extra = { videos: vids.map(videoCard) };
    const rel = await sql`select id, name, country, people, kind, photo, story from zl_foods where country = ${f.country} and id <> ${id} and story is not null order by random() limit 6`;
    extra.related = rel.map((r) => foodCard(r, null));
  } else if (type === 'tribe') {
    let [t] = await sql`select id, name, region, countries, photo, story from zl_tribes where id = ${id}`;
    if (!t) fail(404, 'People not found');
    if (!t.story?.long) {
      t.story = (await longStory('tribe', t).catch(() => null)) || t.story || (await tribeStory(t));
      if (t.story) await sql`update zl_tribes set story = ${j(t.story)} where id = ${id}`;
    }
    card = tribeCard(t);
    story = t.story;
    const fd = await sql`select id, name, country, people, kind, photo, story from zl_foods where lower(people) like ${'%' + norm(t.name.split(' ')[0]) + '%'} limit 8`;
    extra = { foods: fd.map((r) => foodCard(r, null)) };
  } else fail(400, 'Unknown type');
  const [dec] = await decorate([card], u.id);
  const gallery = await sql`select uid id, img, thumb, color, w, h, by, alt from zl_gallery where kind = ${type} and ref = ${id} order by w desc, id limit 12`.catch(() => []);
  return { item: dec, story, gallery, ...extra };
}

/** GET /zl/public/collage — a handful of real African photos for the welcome screen (no sign-in needed) */
export async function collage(req) {
  const rows = await sql`select thumb, by, color from zl_gallery where w >= 2400 order by random() limit 18`.catch(() => []);
  return { photos: rows.map((r) => ({ thumb: r.thumb, by: r.by, color: r.color })) };
}

/** GET /zl/video?id= — one video with a few related ones */
export async function exploreVideo(req) {
  const u = await requireUser(req);
  const id = String(q(req).get('id') || '').slice(0, 20);
  const [v] = await sql`select * from zl_videos where yt = ${id}`;
  if (!v) fail(404, 'Video not found');
  const rel = await sql`select * from zl_videos where cat = ${v.cat} and yt <> ${id} and (ref = ${v.ref} or random() < 0.1) order by random() limit 8`;
  const [dec] = await decorate([videoCard(v)], u.id);
  return { video: dec, related: rel.map(videoCard) };
}

// ---------------------------------------------------------------- seeding (protected by a token that is only on the server)
function seedAuth(req) {
  const t = String(req.headers['x-seed-token'] || '');
  const want = process.env.ZL_SEED_TOKEN || '';
  const a = Buffer.from(t), b = Buffer.from(want);
  if (!want || a.length !== b.length || !crypto.timingSafeEqual(a, b)) fail(404, 'Not found');
}

/** POST /zl/admin/seed {action} — loads videos and dishes, resolves photos and writes stories in small batches */
export async function seed(req) {
  seedAuth(req);
  const b = await readBody(req, 4 * 1024 * 1024);
  const out = { action: b.action };
  if (b.action === 'videos') {
    let n = 0;
    for (const v of b.items || []) {
      await sql`insert into zl_videos (yt, title, channel, views, dur, ago, cat, ref) values (${v.yt}, ${String(v.title).slice(0, 180)}, ${String(v.channel).slice(0, 80)}, ${v.views}, ${v.dur}, ${v.ago || ''}, ${v.cat}, ${String(v.ref).toLowerCase() === v.ref ? v.ref : v.ref})
                on conflict (yt) do update set views = excluded.views, cat = excluded.cat, ref = excluded.ref`;
      n++;
    }
    out.saved = n;
  } else if (b.action === 'foods') {
    let n = 0;
    for (const f of b.items || []) {
      await sql`insert into zl_foods (id, name, country, people, kind) values (${f.id}, ${f.name}, ${f.country}, ${f.people}, ${f.kind}) on conflict (id) do update set name = excluded.name, country = excluded.country, people = excluded.people, kind = excluded.kind`;
      n++;
    }
    for (const t of TRIBES) await sql`insert into zl_tribes (id, name, region, countries) values (${t[0]}, ${t[1]}, ${t[2]}, ${t[3]}) on conflict (id) do nothing`;
    out.saved = n;
  } else if (b.action === 'foodwork') {
    const rows = await sql`select id, name, country, people, kind, photo, story from zl_foods where story is null or photo is null order by id limit ${Math.min(Number(b.n) || 4, 8)}`;
    out.done = [];
    await Promise.all(rows.map(async (f) => {
      try {
        if (!f.story) {
          const st = await foodStory(f);
          if (st) await sql`update zl_foods set story = ${j(st)} where id = ${f.id}`;
        }
        if (!f.photo) {
          const key = norm(f.name.split(' and ')[0]).replace(/\b(with|and)\b.*$/, '').trim();
          const photo = await findPhoto([`${f.name} ${f.country}`, `${key} african food`, `${key} dish`], key, f.country, 'food').catch(() => null);
          if (photo) await sql`update zl_foods set photo = ${j(photo)} where id = ${f.id}`;
        }
        out.done.push(f.id);
      } catch (e) {
        out.done.push(f.id + '!');
      }
    }));
    const [left] = await sql`select count(*)::int n from zl_foods where story is null`;
    out.left = left.n;
  } else if (b.action === 'tribework') {
    const rows = await sql`select id, name, region, countries from zl_tribes where story is null or photo is null order by id limit ${Math.min(Number(b.n) || 4, 8)}`;
    out.done = [];
    await Promise.all(rows.map(async (t) => {
      const st = await tribeStory(t);
      if (st) await sql`update zl_tribes set story = ${j(st)} where id = ${t.id}`;
      const photo = await findPhoto([`${t.name} people`, `${t.name} culture traditional`, `${t.countries.split(',')[0]} traditional culture`], t.name.split(' ')[0], '', 'people').catch(() => null);
      if (photo) await sql`update zl_tribes set photo = ${j(photo)} where id = ${t.id}`;
      else await sql`update zl_tribes set photo = ${j({ none: true })} where id = ${t.id} and photo is null`;
      out.done.push(t.id);
    }));
  } else if (b.action === 'placework') {
    const all = places();
    const have = await sql`select place_id from zl_place_meta`;
    const seen = new Set(have.map((r) => r.place_id));
    const list = all.filter((p) => !seen.has(p.id) && (!b.country || p.country === b.country) && (!b.cat || p.cat === b.cat)).slice(0, Math.min(Number(b.n) || 5, 10));
    out.done = [];
    for (const pl of list) {
      try {
        const photo = await findPhoto([`${pl.name} ${pl.country}`], pl.name, pl.country, 'place');
        const st = photo ? await placeStory(pl) : null;
        const state = photo && st ? 'ok' : 'none';
        await sql`insert into zl_place_meta (place_id, photo, story, state, tried_at) values (${pl.id}, ${j(photo)}, ${j(st)}, ${state}, now()) on conflict (place_id) do nothing`;
        out.done.push(`${pl.name}:${state}`);
      } catch (e) {
        out.stop = e?.message || 'stopped';
        break;
      }
    }
    const [c] = await sql`select count(*) filter (where state = 'ok')::int ok, count(*)::int tried from zl_place_meta`;
    out.ok = c.ok;
    out.tried = c.tried;
    out.total = all.length;
  } else if (b.action === 'init') {
    await sql`create table if not exists zl_gallery (id bigserial primary key, kind text not null, ref text not null, uid text not null, img text not null, thumb text, color text, blur text, w int, h int, by text, by_url text, alt text, created_at timestamptz default now(), unique (kind, ref, uid))`;
    await sql`create index if not exists zl_gallery_ref on zl_gallery (kind, ref)`;
    out.ok = true;
  } else if (b.action === 'gallery') {
    // b.items: [{kind, ref, name, country, queries:[...], keep, strict}] — one Unsplash search per query, keeps the sharpest relevant photos
    out.done = [];
    for (const it of b.items || []) {
      let added = 0;
      for (const term of it.queries || []) {
        const { results, left, status } = await unsplashSearch(term, 30);
        out.left = left;
        if (status !== 200) { out.stop = `unsplash ${status}`; break; }
        const toks = sig(it.name || '');
        const ranked = results
          .filter((r) => (r.width || 0) >= 2400)
          .map((r) => ({ r, sc: it.strict === false ? 1 : scorePhoto(r, it.name, it.country, it.kind === 'food' ? 'food' : 'place') }))
          .filter((x) => x.sc >= 0 || (it.country && !toks.length))
          .sort((a, c) => c.sc - a.sc || (c.r.likes || 0) - (a.r.likes || 0))
          .slice(0, it.keep || 6);
        for (const { r } of ranked) {
          const g = gphoto(r);
          const ins = await sql`insert into zl_gallery (kind, ref, uid, img, thumb, color, blur, w, h, by, by_url, alt) values (${it.kind}, ${it.ref}, ${g.uid}, ${g.img}, ${g.thumb}, ${g.color}, ${g.blur}, ${g.w}, ${g.h}, ${g.by}, ${g.byUrl}, ${g.alt}) on conflict do nothing returning id`;
          if (ins.length) added++;
        }
        if (left <= 1) { out.stop = 'rate limit used up for this hour'; break; }
      }
      out.done.push(`${it.kind}:${it.ref}:+${added}`);
      if (out.stop) break;
      // the first photo found becomes the card picture, so lists stop showing blanks
      if (added) {
        const [g] = await sql`select uid, img, thumb, color, blur, w, h, by, alt from zl_gallery where kind = ${it.kind} and ref = ${it.ref} order by w desc, id limit 1`;
        const ph = { id: g.uid, img: g.img, thumb: g.thumb, color: g.color, blur: g.blur, w: g.w, h: g.h, by: g.by, alt: g.alt };
        if (it.kind === 'food') await sql`update zl_foods set photo = ${j(ph)} where id = ${it.ref} and (photo is null or photo ? 'none')`;
        else if (it.kind === 'tribe') await sql`update zl_tribes set photo = ${j(ph)} where id = ${it.ref} and (photo is null or photo ? 'none')`;
        else if (it.kind === 'place') await sql`insert into zl_place_meta (place_id, photo, story, state, tried_at) values (${it.ref}, ${j(ph)}, null, 'photo', now()) on conflict (place_id) do update set photo = case when zl_place_meta.photo is null then excluded.photo else zl_place_meta.photo end`;
      }
    }
    const [c] = await sql`select count(*)::int n, count(distinct (kind, ref))::int refs from zl_gallery`;
    out.gallery = c;
  } else if (b.action === 'articles') {
    // b.kind food|tribe|place, b.ids optional, b.n how many (each takes 20 to 40 seconds, so keep it small)
    const kind = b.kind;
    out.done = [];
    let rows = [];
    if (kind === 'food') rows = await sql`select id, name, country, people, kind from zl_foods where story is null or not (story ? 'long') order by id limit ${Math.min(Number(b.n) || 1, 3)}`;
    else if (kind === 'tribe') rows = await sql`select id, name, region, countries from zl_tribes where story is null or not (story ? 'long') order by id limit ${Math.min(Number(b.n) || 1, 3)}`;
    else if (kind === 'place') {
      const ids = (b.ids || []).slice(0, 3);
      rows = places().filter((p) => ids.includes(p.id));
    } else fail(400, 'kind?');
    await Promise.all(rows.map(async (row) => {
      const st = await longStory(kind, row);
      if (!st) return out.done.push(`${row.id}:failed`);
      if (kind === 'food') await sql`update zl_foods set story = ${j(st)} where id = ${row.id}`;
      else if (kind === 'tribe') await sql`update zl_tribes set story = ${j(st)} where id = ${row.id}`;
      else await sql`insert into zl_place_meta (place_id, photo, story, state, tried_at) values (${row.id}, null, ${j(st)}, 'photo', now()) on conflict (place_id) do update set story = excluded.story`;
      out.done.push(`${row.id}:${st.words}w`);
    }));
    if (kind === 'food') out.left = (await sql`select count(*)::int n from zl_foods where story is null or not (story ? 'long')`)[0].n;
    if (kind === 'tribe') out.left = (await sql`select count(*)::int n from zl_tribes where story is null or not (story ? 'long')`)[0].n;
  } else if (b.action === 'flwprobe') {
    const token = await flwAuth();
    out.base = flwBase();
    out.r = [];
    for (const p of b.paths || []) {
      try {
        const r = await fetch(`${flwBase()}${p}`, { headers: { Authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(15000) });
        out.r.push([p, r.status, (await r.text()).slice(0, 300)]);
      } catch (e) {
        out.r.push([p, 0, String(e.message)]);
      }
    }
  } else if (b.action === 'stats') {
    const [v] = await sql`select count(*)::int n from zl_videos`;
    const [f] = await sql`select count(*) filter (where story is not null)::int s, count(*) filter (where photo is not null)::int p, count(*)::int n from zl_foods`;
    const [t] = await sql`select count(*) filter (where story is not null)::int s, count(*) filter (where photo is not null and not (photo ? 'none'))::int p from zl_tribes`;
    const [pm] = await sql`select count(*) filter (where state = 'ok')::int ok, count(*)::int tried from zl_place_meta`;
    Object.assign(out, { videos: v.n, foods: f, tribes: t, places: pm });
  } else fail(400, 'Unknown action');
  return out;
}
