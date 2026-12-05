// ZuaLingo travel: Nuru books flights and hotels in Africa through a chat.
// The flight/hotel provider plugs in below (adapter). Until its key is set, searches answer
// "opening soon" and the trip is saved so the person is told the moment booking opens.
// Nothing here invents a flight, a fare or a hotel.
import crypto from 'node:crypto';
import { sql } from './db.js';
import { fail, limit, readBody, requireUser } from './core.js';
import { sendMail } from './mail.js';

const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
async function notify(userId, kind, text, data = {}) {
  await sql`insert into notifications (user_id, kind, text, data) values (${userId}, ${kind}, ${text}, ${JSON.stringify(data)})`;
}

// ------------------------------------------------------------------ provider adapter
// Fill these in when the provider's API arrives. Each returns plain objects in the shapes below.
const provider = {
  ready: () => !!process.env.TRAVEL_API_KEY,
  /** -> [{id, airline, logo, flightNo, from, to, depart, arrive, stops, duration, cabin, price, currency, bags, refundable}] */
  async searchFlights(/* trip */) {
    fail(503, 'not_ready');
  },
  /** -> [{id, name, photo, stars, rating, area, price, currency, nights, refundable, perks:[]}] */
  async searchHotels(/* trip */) {
    fail(503, 'not_ready');
  },
  /** price check right before payment -> {price, currency, expiresAt} */
  async quote(/* kind, offerId */) {
    fail(503, 'not_ready');
  },
  /** after payment -> {pnr|confirmation, tickets:[], details:{}} */
  async book(/* kind, offer, travellers, contact */) {
    fail(503, 'not_ready');
  },
  /** -> {status:'scheduled'|'delayed'|'boarding'|'departed'|'landed'|'cancelled', gate, terminal, departEst, arriveEst, note} */
  async status(/* booking */) {
    return null;
  },
};
export function useTravelProvider(p) {
  Object.assign(provider, p);
}

// ------------------------------------------------------------------ validation
const IATA = /^[A-Z]{3}$/;
const day = (v, name) => {
  const s = String(v || '');
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s) || Number.isNaN(Date.parse(s))) fail(400, `Check the ${name}`);
  const d = new Date(s + 'T00:00:00Z');
  const today = new Date(new Date().toISOString().slice(0, 10) + 'T00:00:00Z');
  if (d < today) fail(400, `The ${name} is in the past`);
  if (d - today > 360 * 86400000) fail(400, `The ${name} is too far ahead`);
  return s;
};
const int = (v, lo, hi, name) => {
  const n = Number(v ?? lo);
  if (!Number.isInteger(n) || n < lo || n > hi) fail(400, `Check the ${name}`);
  return n;
};
function cleanTrip(t = {}) {
  const kind = t.kind === 'hotel' ? 'hotel' : 'flight';
  if (kind === 'flight') {
    const from = String(t.fromCode || '').toUpperCase();
    const to = String(t.toCode || '').toUpperCase();
    if (!IATA.test(from) || !IATA.test(to) || from === to) fail(400, 'Check the airports');
    const depart = day(t.depart, 'departure date');
    const ret = t.return ? day(t.return, 'return date') : null;
    if (ret && ret < depart) fail(400, 'Return is before departure');
    const adults = int(t.adults, 1, 9, 'number of adults');
    const children = int(t.children ?? 0, 0, 8, 'number of children');
    const infants = int(t.infants ?? 0, 0, adults, 'number of infants');
    const cabin = ['economy', 'premium', 'business', 'first'].includes(t.cabin) ? t.cabin : 'economy';
    return { kind, from, to, fromName: String(t.from || from).slice(0, 60), toName: String(t.to || to).slice(0, 60), depart, return: ret, adults, children, infants, cabin };
  }
  const city = String(t.city || '').trim().slice(0, 60);
  if (city.length < 2) fail(400, 'Check the city');
  const checkin = day(t.checkin, 'check-in date');
  const checkout = day(t.checkout, 'check-out date');
  if (checkout <= checkin) fail(400, 'Check-out must be after check-in');
  return { kind, city, checkin, checkout, guests: int(t.guests, 1, 12, 'number of guests'), rooms: int(t.rooms ?? 1, 1, 6, 'number of rooms') };
}

// ------------------------------------------------------------------ Nuru's travel brain
/** The part of Nuru's instructions used when a trip is being planned. */
export function travelPrompt(trip, placeName) {
  const today = new Date().toISOString().slice(0, 10);
  return `
TRAVEL MODE. You are also a loving, playful travel buddy who books flights and hotels within Africa (and to Africa). Today is ${today}.
Gather the trip in a natural chat, ONE question at a time, warm and fun (like a friend who is excited for them), never like a form.
For a flight you need: where they fly from (city + IATA airport code), where to (city + IATA code), departure date, one-way or return (and return date), who is travelling (adults 12+, children 2-11, infants under 2), and cabin (default economy).
For a hotel you need: city, check-in date, check-out date, number of guests and rooms.
Turn words like "next Friday" or "Christmas" into exact YYYY-MM-DD dates and SAY the date back so they can correct you. If a city has several airports, pick the main one and mention it.
Never invent flights, prices, hotels, availability or visa rules. Results come from the booking system, not from you. If they ask about visas or entry rules, tell them to confirm with the embassy or airline.
${placeName ? `They started from the place "${placeName}"; suggest the nearest airport city for it.` : ''}
Current trip so far (JSON): ${JSON.stringify(trip || {})}
In your JSON answer ALSO include "trip": the updated trip object with keys kind ("flight"|"hotel"), from, fromCode, to, toCode, depart, return (or null), adults, children, infants, cabin, city, checkin, checkout, guests, rooms (omit what you don't know yet), and "ready": true only when every needed field is known AND the person has confirmed the summary. When ready, your reply says you're searching now. Suggestions should be quick answers to your question (e.g. "Just me", "Return trip", "Next Friday").`;
}

// ------------------------------------------------------------------ search
async function search(req, kind) {
  const u = await requireUser(req);
  const b = await readBody(req);
  await limit(`tsearch:${u.id}`, 60, 3600);
  const trip = cleanTrip({ ...(b.trip || {}), kind });
  if (!provider.ready()) {
    const [r] = await sql`insert into zl_trip_requests (user_id, trip) values (${u.id}, ${JSON.stringify(trip)}) returning id`;
    return { ready: false, request: String(r.id), trip, message: 'Booking opens soon. Nuru saved your trip and will tell you the moment it does.' };
  }
  const offers = kind === 'flight' ? await provider.searchFlights(trip) : await provider.searchHotels(trip);
  const id = crypto.randomUUID();
  await sql`insert into zl_offer_sets (id, user_id, kind, trip, offers) values (${id}, ${u.id}, ${kind}, ${JSON.stringify(trip)}, ${JSON.stringify(offers)})`;
  return { ready: true, set: id, trip, offers };
}
export const flights = (req) => search(req, 'flight');
export const hotels = (req) => search(req, 'hotel');

// ------------------------------------------------------------------ booking
const NAME = /^[\p{L}][\p{L} .'-]{0,48}$/u;
function travellers(list, trip) {
  const need = trip.kind === 'flight' ? trip.adults + trip.children + trip.infants : 1;
  if (!Array.isArray(list) || list.length !== need) fail(400, `Add details for ${need} traveller${need > 1 ? 's' : ''}`);
  return list.map((t, i) => {
    const first = String(t.first || '').trim();
    const last = String(t.last || '').trim();
    if (!NAME.test(first) || !NAME.test(last)) fail(400, `Check traveller ${i + 1}'s name (as on the passport)`);
    const dob = String(t.dob || '');
    if (trip.kind === 'flight' && !/^\d{4}-\d{2}-\d{2}$/.test(dob)) fail(400, `Add traveller ${i + 1}'s date of birth`);
    return { first, last, dob, gender: ['m', 'f', 'x'].includes(t.gender) ? t.gender : 'x', doc: String(t.doc || '').replace(/[^A-Za-z0-9]/g, '').slice(0, 20) };
  });
}

/** POST /zl/travel/hold {set, offer, travellers[], phone} — re-checks the price and creates a booking to pay for */
export async function hold(req) {
  const u = await requireUser(req);
  const b = await readBody(req, 32 * 1024);
  await limit(`thold:${u.id}`, 30, 3600);
  const [s] = await sql`select * from zl_offer_sets where id = ${String(b.set || '')} and user_id = ${u.id} and created_at > now() - interval '40 minutes'`;
  if (!s) fail(410, 'Those results expired. Ask Nuru to search again.');
  const offer = (s.offers || []).find((o) => o.id === b.offer);
  if (!offer) fail(404, 'That option is no longer available');
  const people = travellers(b.travellers, s.trip);
  const phone = String(b.phone || '').replace(/[^\d+]/g, '').slice(0, 16);
  if (phone.length < 8) fail(400, 'Add a phone number for travel updates');
  const q = await provider.quote(s.kind, offer);
  const ref = `ZT${Date.now().toString(36).toUpperCase()}${crypto.randomBytes(2).toString('hex').toUpperCase()}`;
  await sql`insert into zl_bookings (ref, user_id, kind, trip, offer, travellers, phone, amount, currency, status)
    values (${ref}, ${u.id}, ${s.kind}, ${JSON.stringify(s.trip)}, ${JSON.stringify(offer)}, ${JSON.stringify(people)}, ${phone}, ${q.price}, ${q.currency}, 'awaiting_payment')`;
  await notify(u.id, 'trip', `Nuru is holding your ${s.kind} while you pay ✈️`, { trip: ref });
  return { ref, amount: q.price, currency: q.currency, expiresAt: q.expiresAt || null };
}

/** Called by payments once Flutterwave confirms the money. Books with the provider and emails the itinerary. */
export async function afterPaid(ref) {
  const [bk] = await sql`update zl_bookings set status = 'paid' where ref = ${ref} and status = 'awaiting_payment' returning *`;
  if (!bk) return;
  if (bk.kind === 'bill') return (await import('./bills.js')).buy(bk);
  const [u] = await sql`select id, email, name, username from users where id = ${bk.user_id}`;
  try {
    const out = await provider.book(bk.kind, bk.offer, bk.travellers, { email: u.email, phone: bk.phone });
    await sql`update zl_bookings set status = 'confirmed', pnr = ${out.pnr || out.confirmation || null}, details = ${JSON.stringify(out)} where ref = ${ref}`;
    await notify(u.id, 'trip', `You're booked! 🎉 ${bk.kind === 'flight' ? `${bk.trip.fromName} → ${bk.trip.toName}` : bk.trip.city}. Your ticket is in My Trips and your email.`, { trip: ref });
    await emailItinerary(u, { ...bk, status: 'confirmed', pnr: out.pnr || out.confirmation, details: out });
  } catch (e) {
    console.error('book failed', ref, e?.message);
    await sql`update zl_bookings set status = 'needs_attention' where ref = ${ref}`;
    await notify(u.id, 'trip', "Hmm, the airline didn't confirm your booking yet. Don't worry: your payment is safe and our team is on it. Nuru will update you here.", { trip: ref });
  }
}

async function emailItinerary(u, bk) {
  const t = bk.trip, o = bk.offer;
  const rows = bk.kind === 'flight'
    ? [['Route', `${t.fromName} (${t.from}) → ${t.toName} (${t.to})`], ['Flight', `${o.airline || ''} ${o.flightNo || ''}`], ['Departs', String(o.depart || t.depart)], ['Arrives', String(o.arrive || '')], ['Cabin', t.cabin], ['Travellers', bk.travellers.map((p) => `${p.first} ${p.last}`).join(', ')]]
    : [['Hotel', o.name || ''], ['City', t.city], ['Check-in', t.checkin], ['Check-out', t.checkout], ['Guests', String(t.guests)], ['Rooms', String(t.rooms)]];
  const table = `<table style="width:100%;border-collapse:collapse;margin:14px 0">${rows.map(([k, v]) => `<tr><td style="padding:8px 0;color:#68778a;width:110px">${esc(k)}</td><td style="padding:8px 0;font-weight:700;color:#14233a">${esc(v)}</td></tr>`).join('')}</table>`;
  const html = `Booking reference <b style="font-size:18px;letter-spacing:2px">${esc(bk.pnr || bk.ref)}</b><br>ZuaLingo reference ${esc(bk.ref)}${table}
Paid: <b>${esc(bk.currency)} ${esc(bk.amount)}</b><br><br>Print this email or show it at the ${bk.kind === 'flight' ? 'airport' : 'hotel'} with your ID. Live updates are in ZuaLingo → My Trips.<br><br>Have the best time! 💚 — Nuru`;
  const text = `${bk.kind === 'flight' ? 'Flight' : 'Hotel'} booked. Reference ${bk.pnr || bk.ref}.\n${rows.map(([k, v]) => `${k}: ${v}`).join('\n')}\nPaid ${bk.currency} ${bk.amount}`;
  try {
    await sendMail(u.email, `Your ${bk.kind} is booked: ${bk.pnr || bk.ref}`, bk.kind === 'flight' ? "You're flying! ✈️" : 'Your stay is booked! 🏨', html, text);
  } catch (e) {
    console.error('itinerary mail', e?.message);
  }
}

const tripJson = (b) => ({
  ref: b.ref, kind: b.kind, status: b.status, trip: b.trip, offer: b.offer, travellers: b.travellers, amount: Number(b.amount), currency: b.currency,
  pnr: b.pnr, live: b.live || null, at: +new Date(b.created_at),
});

/** GET /zl/trips — bookings and saved trip requests */
export async function trips(req) {
  const u = await requireUser(req);
  const [b, r] = await Promise.all([
    sql`select * from zl_bookings where user_id = ${u.id} and kind in ('flight','hotel') order by created_at desc limit 50`,
    sql`select id, trip, created_at from zl_trip_requests where user_id = ${u.id} and not done order by created_at desc limit 20`,
  ]);
  return { bookings: b.map(tripJson), saved: r.map((x) => ({ id: String(x.id), trip: x.trip, at: +new Date(x.created_at) })), open: provider.ready() };
}

/** GET /zl/trip?ref= — one booking with fresh flight status; Nuru tells the traveller about any change */
export async function trip(req) {
  const u = await requireUser(req);
  const ref = new URL(req.url, 'http://x').searchParams.get('ref');
  const [b] = await sql`select * from zl_bookings where ref = ${String(ref || '')} and user_id = ${u.id}`;
  if (!b) fail(404, 'Trip not found');
  if (b.kind === 'flight' && b.status === 'confirmed') {
    try {
      const s = await provider.status(b);
      if (s && JSON.stringify(s) !== JSON.stringify(b.live)) {
        const prev = b.live || {};
        await sql`update zl_bookings set live = ${JSON.stringify(s)} where ref = ${b.ref}`;
        if (s.status !== prev.status || s.gate !== prev.gate) {
          const line = s.status === 'delayed' ? `Heads up! Your flight is delayed${s.departEst ? ` to ${s.departEst}` : ''}. I'll keep watching it for you 💚`
            : s.status === 'cancelled' ? "Oh no, your flight was cancelled. 😢 Open My Trips — we'll help you rebook."
            : s.gate && s.gate !== prev.gate ? `Gate update: you're at gate ${s.gate}${s.terminal ? `, terminal ${s.terminal}` : ''}. ✈️`
            : `Flight update: ${s.status}.`;
          await notify(u.id, 'trip', line, { trip: b.ref });
        }
        b.live = s;
      }
    } catch {}
  }
  return { booking: tripJson(b) };
}
