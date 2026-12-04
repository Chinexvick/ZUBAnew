// Native-speaker review. Reviewers see only their languages; admins see all.
//   GET  /api/review?action=queue                         my languages with open work
//   GET  /api/review?action=next&language=&kind=          next item I have not answered
//   GET  /api/review?action=audio&id=                     the item's audio (signed-in only)
//   POST /api/review?action=answer                        {item_id, verdict, rating?, sounds_native?, correction?, comment?}
//   GET  /api/review?action=mine                          my recent answers
//   GET  /api/review?action=results&language=             (admin/viewer) answers with corrections
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { sql, send, handle, requireRole, body, str, audit, voiceSample } from './_lib/server.js';
import { catalogue } from './_lib/state.js';

const NAMES = Object.fromEntries(catalogue.languages.map((l) => [l.code, l.name]));
const VERDICTS = ['correct', 'wrong', 'fixed', 'skip', 'bad_audio', 'wrong_text'];
// GET ?action=disputes  (admin/viewer) items where native reviewers disagree and nobody has adjudicated

export default handle(async (req: VercelRequest, res: VercelResponse) => {
  const me = await requireRole(req, res, ['admin', 'reviewer', 'viewer']);
  if (!me) return;
  const action = String(req.query.action || '');
  const all = me.role !== 'reviewer';
  const langs = me.languages;
  const canSee = (lang: string) => all || langs.includes(lang);

  if (req.method === 'GET' && action === 'queue') {
    const rows = all
      ? await sql`select language, kind, count(*) filter (where status = 'open' and not exists (select 1 from review_answers a where a.item_id = i.id and a.user_id = ${me.id})) as todo,
                         count(*) filter (where status = 'open') as open from review_items i where status <> 'archived' group by 1, 2 order by 1, 2`
      : await sql`select language, kind, count(*) filter (where status = 'open' and not exists (select 1 from review_answers a where a.item_id = i.id and a.user_id = ${me.id})) as todo,
                         count(*) filter (where status = 'open') as open from review_items i where status <> 'archived' and language = any(${langs}) group by 1, 2 order by 1, 2`;
    const [mine] = await sql`select count(*)::int as total, count(*) filter (where at > now() - interval '1 day')::int as today from review_answers where user_id = ${me.id}`;
    return send(res, 200, {
      me: { name: me.name, email: me.email, role: me.role, languages: langs, native_of: me.native_of },
      queue: rows.map((r) => ({ ...r, todo: Number(r.todo), open: Number(r.open), name: NAMES[r.language as string] || r.language })),
      done: mine,
    });
  }

  if (req.method === 'GET' && action === 'next') {
    const language = str(req.query.language, 20);
    const kind = str(req.query.kind, 20);
    if (!canSee(language)) return send(res, 403, { error: 'This language is not assigned to you.' });
    const [it] = await sql`select id, kind, language, model, voice, prompt, output, (audio_b64 is not null) as has_audio, needed,
                                  (select count(*) from review_answers a where a.item_id = i.id)::int as answers
                           from review_items i where status = 'open' and language = ${language} and (${kind} = '' or kind = ${kind})
                             and not exists (select 1 from review_answers a where a.item_id = i.id and a.user_id = ${me.id})
                           order by (select count(*) from review_answers a where a.item_id = i.id) desc, id limit 1`;
    return send(res, 200, { item: it ?? null, language_name: NAMES[language] || language });
  }

  if (req.method === 'GET' && action === 'audio') {
    const id = Number(req.query.id);
    const [it] = await sql`select language, audio_b64, audio_mime from review_items where id = ${id}`;
    if (!it?.audio_b64 || !canSee(it.language as string)) return send(res, 404, { error: 'No audio.' });
    const buf = Buffer.from(it.audio_b64 as string, 'base64');
    res.setHeader('Content-Type', (it.audio_mime as string) || 'audio/mpeg');
    res.setHeader('Cache-Control', 'private, max-age=600');
    res.setHeader('Content-Length', String(buf.length));
    res.status(200).send(buf);
    return;
  }

  if (req.method === 'GET' && action === 'voice-sample') {
    if (!all) return send(res, 403, { error: 'Admins only.' });
    const v = await voiceSample(str(req.query.name, 120));
    if (!v) return send(res, 404, { error: 'No sample yet.' });
    res.setHeader('Content-Type', v.mime);
    res.setHeader('Cache-Control', 'private, max-age=600');
    res.status(200).send(v.buf);
    return;
  }

  if (req.method === 'GET' && action === 'mine') {
    const rows = await sql`select a.at, a.verdict, a.rating, a.correction, i.language, i.kind, i.output from review_answers a join review_items i on i.id = a.item_id
                           where a.user_id = ${me.id} order by a.at desc limit 30`;
    return send(res, 200, { rows });
  }

  if (req.method === 'GET' && action === 'results') {
    if (!all) return send(res, 403, { error: 'Admins only.' });
    const language = str(req.query.language, 20);
    const rows = await sql`select a.at, a.verdict, a.rating, a.sounds_native, a.correction, a.comment, u.name, u.email,
                                  (i.language = any(u.native_of)) as native, i.kind, i.prompt, i.output, i.model
                           from review_answers a join review_items i on i.id = a.item_id join admin_users u on u.id = a.user_id
                           where (${language} = '' or i.language = ${language}) order by a.at desc limit 100`;
    return send(res, 200, { rows });
  }

  if (req.method === 'GET' && action === 'disputes') {
    if (!all) return send(res, 403, { error: 'Admins only.' });
    const rows = await sql`
      select i.id, i.kind, i.language, i.model, i.prompt, i.output, i.reference,
             json_agg(json_build_object('name', coalesce(nullif(u.name, ''), u.email), 'verdict', a.verdict, 'correction', a.correction, 'comment', a.comment)) as answers
      from review_items i join review_answers a on a.item_id = i.id join admin_users u on u.id = a.user_id
      where i.adjudicated is null and a.verdict <> 'skip' and i.language = any(u.native_of)
      group by i.id
      having count(*) filter (where a.verdict = 'correct') > 0 and count(*) filter (where a.verdict <> 'correct') > 0
      order by i.id limit 50`;
    return send(res, 200, { rows });
  }

  if (req.method === 'POST' && action === 'answer') {
    if (me.role === 'viewer') return send(res, 403, { error: 'Viewers cannot review.' });
    const b = body(req);
    const id = Number(b.item_id);
    const verdict = str(b.verdict, 20);
    if (!VERDICTS.includes(verdict)) return send(res, 400, { error: 'Pick an answer.' });
    const [it] = await sql`select language, kind, needed, status from review_items where id = ${id}`;
    if (!it || !canSee(it.language as string)) return send(res, 404, { error: 'Item not found.' });
    if (it.status !== 'open') return send(res, 409, { error: 'This item is already finished.' });
    const rating = b.rating === undefined || b.rating === null ? null : Math.round(Number(b.rating));
    if (rating !== null && !(rating >= 1 && rating <= 5)) return send(res, 400, { error: 'Rating must be 1–5.' });
    if (it.kind === 'voice' && verdict !== 'skip' && rating === null) return send(res, 400, { error: 'Rate how natural the voice sounds.' });
    const correction = str(b.correction, 2000) || null;
    if (verdict === 'fixed' && !correction) return send(res, 400, { error: 'Type the corrected text.' });
    await sql`insert into review_answers (item_id, user_id, verdict, rating, sounds_native, correction, comment)
              values (${id}, ${me.id}, ${verdict}, ${rating}, ${typeof b.sounds_native === 'boolean' ? b.sounds_native : null}, ${correction}, ${str(b.comment, 500) || null})
              on conflict (item_id, user_id) do nothing`;
    await sql`update review_items set status = 'closed' where id = ${id} and status = 'open'
              and (select count(*) from review_answers a where a.item_id = ${id} and a.verdict <> 'skip') >= needed`;
    const [{ n }] = await sql`select count(*)::int as n from review_answers where user_id = ${me.id}`;
    if (n % 25 === 1) await audit(me.email, 'review.progress', `lang:${it.language}`, { answers: n });
    return send(res, 200, { ok: true });
  }

  send(res, 400, { error: 'Unknown action' });
});
