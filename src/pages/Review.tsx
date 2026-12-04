import { useCallback, useEffect, useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, Empty, Field, Icon, Pill, Seg, useToast } from '../ui';

const KIND: Record<string, [string, string]> = {
  restore: ['Tone & spelling check', 'Is the text written correctly, with the right tone marks and letters?'],
  clip: ['Recording check', 'Does the recording match the words, and is the audio clean?'],
  voice: ['Voice check', 'Does Nuru sound like a real native speaker?'],
  translation: ['Translation check', 'Does the translation keep the meaning and respect?'],
  numbers: ['Number reading check', 'Is this how a native speaker says this number?'],
};

export default function Review() {
  const { me, arg } = useData();
  const isAdmin = me.role !== 'reviewer';
  const [tab, setTab] = useState<'review' | 'results' | 'add'>('review');
  return (
    <>
      {isAdmin && <Seg value={tab} onChange={setTab} options={[['review', 'Review'], ['results', 'Results & corrections'], ['add', 'Add a check']]} />}
      {tab === 'review' && <Workspace initial={arg} />}
      {tab === 'results' && <Results />}
      {tab === 'add' && <AddCheck />}
    </>
  );
}

function Workspace({ initial }: { initial: string }) {
  const { me } = useData();
  const [q, setQ] = useState<any>(null);
  const [lang, setLang] = useState<string>(initial || '');
  const [kind, setKind] = useState('');
  const load = useCallback(() => api('/api/review?action=queue').then(setQ), []);
  useEffect(() => { load(); }, [load]);
  if (!q) return <div className="empty">Loading…</div>;
  const byLang: Record<string, { name: string; todo: number; open: number; kinds: Record<string, number> }> = {};
  for (const r of q.queue) {
    const x = (byLang[r.language] ||= { name: r.name, todo: 0, open: 0, kinds: {} });
    x.todo += r.todo; x.open += r.open; x.kinds[r.kind] = (x.kinds[r.kind] || 0) + r.todo;
  }
  const langs = Object.entries(byLang).sort((a, b) => b[1].todo - a[1].todo);
  if (lang && byLang[lang]) return <Task lang={lang} name={byLang[lang].name} kind={kind} kinds={byLang[lang].kinds} setKind={setKind} back={() => { setLang(''); load(); }} />;
  return (
    <>
      <div className="hero hero--sm">
        <h2>{me.role === 'reviewer' ? `Welcome${me.name ? `, ${me.name}` : ''}` : 'Native review'}</h2>
        <p>Native speakers check what Nuru writes and how it sounds. Your answers decide whether a model or voice can go live. You've reviewed <b>{q.done.total}</b> items ({q.done.today} today).</p>
      </div>
      <Card title="Pick a language" sub={me.role === 'reviewer' ? 'Only the languages assigned to you are shown.' : 'All languages with review work.'}>
        {langs.length ? (
          <div className="lgrid">
            {langs.map(([code, x]) => (
              <button key={code} className="lcard" onClick={() => setLang(code)} disabled={!x.todo}>
                <b>{x.name}</b>
                <span>{x.todo ? `${x.todo} for you` : 'All done 🎉'}</span>
                <div className="row">{Object.entries(x.kinds).filter(([, n]) => n).map(([k, n]) => <Pill key={k} dot={false}>{KIND[k]?.[0].split(' ')[0]} {n}</Pill>)}</div>
                {(me.native_of || []).includes(code) && <em className="lcard__native">Native</em>}
              </button>
            ))}
          </div>
        ) : <Empty title="Nothing to review yet">New checks arrive when the engine trains or tests a model.</Empty>}
      </Card>
    </>
  );
}

function Task({ lang, name, kind, kinds, setKind, back }: { lang: string; name: string; kind: string; kinds: Record<string, number>; setKind: (k: string) => void; back: () => void }) {
  const toast = useToast();
  const [it, setIt] = useState<any>(undefined);
  const [mode, setMode] = useState<'' | 'fix'>('');
  const [fix, setFix] = useState('');
  const [rating, setRating] = useState(0);
  const [native, setNative] = useState<boolean | null>(null);
  const [comment, setComment] = useState('');
  const [busy, setBusy] = useState(false);
  const [count, setCount] = useState(0);
  const next = useCallback(async () => {
    setIt(undefined); setMode(''); setFix(''); setRating(0); setNative(null); setComment('');
    const r = await api(`/api/review?action=next&language=${lang}&kind=${kind}`);
    setIt(r.item);
  }, [lang, kind]);
  useEffect(() => { next(); }, [next]);
  const answer = async (verdict: string, extra: Record<string, unknown> = {}) => {
    setBusy(true);
    try {
      await api('/api/review?action=answer', { body: { item_id: it.id, verdict, comment: comment || undefined, ...extra } });
      setCount((c) => c + (verdict === 'skip' ? 0 : 1));
      await next();
    } catch (x) { toast((x as Error).message, 'err'); } finally { setBusy(false); }
  };
  const kindOpts: [string, string][] = [['', 'All'], ...Object.keys(kinds).map((k) => [k, KIND[k]?.[0] || k] as [string, string])];
  return (
    <>
      <div className="spread">
        <button className="btn btn--sm" onClick={back}>‹ Languages</button>
        <span className="pill pill--mint"><i /> {count} done this session</span>
      </div>
      <Seg value={kind} onChange={setKind} options={kindOpts} />
      {it === undefined ? <div className="empty">Loading…</div> : it === null ? (
        <Card><Empty title={`All done for ${name}`}>Thank you! Check back later for more.</Empty><button className="btn btn--block" onClick={back}>Choose another language</button></Card>
      ) : (
        <section className="task">
          <div className="task__head">
            <Pill tone="deep" dot={false}>{name}</Pill>
            <b>{KIND[it.kind]?.[0]}</b>
            <span className="muted">{it.answers}/{it.needed} reviewers so far</span>
          </div>
          <p className="task__q">{KIND[it.kind]?.[1]}</p>

          {it.has_audio && <audio className="task__audio" controls autoPlay={false} src={`/api/review?action=audio&id=${it.id}`} />}

          {it.kind === 'restore' && (
            <>
              <div className="task__label">What the user typed</div>
              <div className="task__plain">{it.prompt}</div>
              <div className="task__label">What Nuru wrote</div>
              <div className="task__out">{it.output}</div>
            </>
          )}
          {it.kind === 'clip' && (<><div className="task__label">Words in the recording</div><div className="task__out">{it.output || it.prompt}</div></>)}
          {it.kind === 'voice' && (<><div className="task__label">Nuru is saying</div><div className="task__out">{it.output || it.prompt}</div></>)}
          {it.kind === 'numbers' && (
            <><div className="task__label">Number</div><div className="task__plain task__num">{it.prompt}</div><div className="task__label">Nuru reads it as</div><div className="task__out">{it.output}</div></>
          )}
          {it.kind === 'translation' && (
            <><div className="task__label">Original</div><div className="task__plain">{it.prompt}</div><div className="task__label">Nuru's translation</div><div className="task__out">{it.output}</div></>
          )}

          {it.kind === 'voice' ? (
            <>
              <div className="task__label">How natural does it sound?</div>
              <div className="stars" role="radiogroup" aria-label="Naturalness 1 to 5">
                {[1, 2, 3, 4, 5].map((n) => (
                  <button key={n} type="button" className={n <= rating ? 'on' : ''} aria-label={`${n} star${n > 1 ? 's' : ''}`} onClick={() => setRating(n)}><Icon n="star" size={30} /></button>
                ))}
                <span className="muted">{['', 'Robotic', 'Poor', 'OK', 'Good', 'Like a real person'][rating]}</span>
              </div>
              <div className="task__label">Does it sound like a native speaker?</div>
              <Seg value={native === null ? '' : native ? 'y' : 'n'} onChange={(v) => setNative(v === 'y')} options={[['y', 'Yes'], ['n', 'No']]} />
              <Field label="Anything wrong? (optional)"><input className="input" value={comment} onChange={(e) => setComment(e.target.value)} placeholder="e.g. the tone on 'ọkọ' is wrong" /></Field>
              <div className="task__actions">
                <button className="btn btn--deep btn--lg" disabled={busy || !rating} onClick={() => answer(rating >= 4 ? 'correct' : 'wrong', { rating, sounds_native: native })}>Submit</button>
                <button className="btn btn--lg" disabled={busy} onClick={() => answer('skip')}>Skip</button>
              </div>
            </>
          ) : mode === 'fix' ? (
            <>
              <Field label="Type it the right way"><textarea className="input input--big" rows={3} value={fix} onChange={(e) => setFix(e.target.value)} autoFocus /></Field>
              <Field label="Note (optional)"><input className="input" value={comment} onChange={(e) => setComment(e.target.value)} /></Field>
              <div className="task__actions">
                <button className="btn btn--deep btn--lg" disabled={busy || !fix.trim()} onClick={() => answer(it.kind === 'clip' ? 'wrong_text' : 'fixed', { correction: fix })}>Save correction</button>
                <button className="btn btn--lg" onClick={() => setMode('')}>Cancel</button>
              </div>
            </>
          ) : (
            <div className="task__actions">
              <button className="btn btn--yes btn--lg" disabled={busy} onClick={() => answer('correct')}>✓ {it.kind === 'clip' ? 'Matches' : 'Correct'}</button>
              <button className="btn btn--lg" disabled={busy} onClick={() => { setFix(it.output || it.prompt); setMode('fix'); }}>✎ {it.kind === 'clip' ? 'Fix the words' : 'Fix it'}</button>
              {it.kind === 'clip' ? <button className="btn btn--no btn--lg" disabled={busy} onClick={() => answer('bad_audio')}>✗ Bad audio</button>
                : <button className="btn btn--no btn--lg" disabled={busy} onClick={() => answer('wrong')}>✗ Wrong</button>}
              <button className="btn btn--ghost btn--lg" disabled={busy} onClick={() => answer('skip')}>Not sure · skip</button>
            </div>
          )}
        </section>
      )}
    </>
  );
}

function Disputes() {
  const { reload } = useData();
  const toast = useToast();
  const [rows, setRows] = useState<any[] | null>(null);
  const load = () => api('/api/review?action=disputes').then((r) => setRows(r.rows));
  useEffect(() => { load(); }, []);
  if (!rows || !rows.length) return null;
  return (
    <Card title={`Disputes (${rows.length})`} sub="Native reviewers disagree on these. Gate 2 stays closed until an admin decides.">
      <div className="list">
        {rows.map((r) => (
          <div className="li li--col" key={r.id}>
            <div className="li__meta">{r.kind} · {r.language}{r.model ? ` · ${r.model}` : ''}</div>
            <div className="task__out" style={{ fontSize: 16 }}>{r.output}</div>
            {r.reference && <div className="li__why">Known correct text: {r.reference}</div>}
            {r.answers.map((a: any, i: number) => <div key={i} className="li__why">{a.name}: <b>{a.verdict}</b>{a.correction ? ` → ${a.correction}` : ''}{a.comment ? ` (“${a.comment}”)` : ''}</div>)}
            <div className="row">
              <button className="btn btn--sm btn--yes" onClick={async () => { await api('/api/admin?action=adjudicate', { body: { item_id: r.id, verdict: 'correct' } }); toast('Decided: correct'); load(); reload(); }}>It is correct</button>
              <button className="btn btn--sm btn--no" onClick={async () => { await api('/api/admin?action=adjudicate', { body: { item_id: r.id, verdict: 'wrong' } }); toast('Decided: wrong'); load(); reload(); }}>It is wrong</button>
            </div>
          </div>
        ))}
      </div>
    </Card>
  );
}

function Results() {
  const { d } = useData();
  const [lang, setLang] = useState('');
  const [rows, setRows] = useState<any[] | null>(null);
  useEffect(() => { api(`/api/review?action=results&language=${lang}`).then((r) => setRows(r.rows)); }, [lang]);
  const langs = [...new Set((d.review as any[]).map((r) => r.language))];
  const names = Object.fromEntries(d.languages.map((l: any) => [l.code, l.name]));
  const VERDICT: Record<string, ['mint' | 'red' | 'amber' | 'off', string]> = { correct: ['mint', 'Correct'], wrong: ['red', 'Wrong'], fixed: ['amber', 'Fixed'], skip: ['off', 'Skipped'], bad_audio: ['red', 'Bad audio'], wrong_text: ['amber', 'Text fixed'] };
  return (
    <>
      <Disputes />
      <div className="grid grid--stats">
        {(d.review as any[]).slice(0, 4).map((r) => (
          <div className="stat" key={r.language + r.kind}><span>{names[r.language] || r.language} · {KIND[r.kind]?.[0]}</span><b>{r.done}/{Number(r.done) + Number(r.open)}</b><small>{r.answers} answers · {r.reviewers} reviewers</small></div>
        ))}
      </div>
      <Card title="Answers & corrections" sub="Corrections from native speakers become training data for the next model." action={
        <select className="input input--sm" value={lang} onChange={(e) => setLang(e.target.value)}><option value="">All languages</option>{langs.map((l) => <option key={l} value={l}>{names[l] || l}</option>)}</select>}>
        {!rows ? <div className="empty">Loading…</div> : !rows.length ? <Empty title="No answers yet">Invite native reviewers from Reviewers & team.</Empty> : (
          <div className="list">
            {rows.map((r, i) => (
              <div className="li" key={i}>
                <div className="li__main">
                  <div className="li__title"><Pill tone={VERDICT[r.verdict][0]}>{VERDICT[r.verdict][1]}</Pill>{r.rating && <span>{'★'.repeat(r.rating)}</span>} <span className="muted">{r.name || r.email}{r.native ? ' · native' : ''}</span></div>
                  <div className="li__meta">{r.output}</div>
                  {r.correction && <div className="li__fix">→ {r.correction}</div>}
                  {r.comment && <div className="li__why">“{r.comment}”</div>}
                </div>
                <span className="li__why">{ago(r.at)}</span>
              </div>
            ))}
          </div>
        )}
      </Card>
    </>
  );
}

function AddCheck() {
  const { d, reload } = useData();
  const toast = useToast();
  const [f, setF] = useState({ kind: 'restore', language: 'yor', prompt: '', output: '', reference: '' });
  const set = (k: string, v: string) => setF((x) => ({ ...x, [k]: v }));
  return (
    <Card title="Add a check by hand" sub="For text checks. Audio checks come from the engine automatically after training.">
      <form onSubmit={async (e) => {
        e.preventDefault();
        try { await api('/api/admin?action=review.create', { body: f }); await reload(); toast('Added to the review queue'); setF((x) => ({ ...x, prompt: '', output: '', reference: '' })); } catch (x) { toast((x as Error).message, 'err'); }
      }}>
        <div className="grid grid--2">
          <Field label="Type"><select className="input" value={f.kind} onChange={(e) => set('kind', e.target.value)}><option value="restore">Tone & spelling</option><option value="numbers">Number reading</option><option value="translation">Translation</option></select></Field>
          <Field label="Language"><select className="input" value={f.language} onChange={(e) => set('language', e.target.value)}>{d.languages.filter((l: any) => l.core).map((l: any) => <option key={l.code} value={l.code}>{l.name}</option>)}</select></Field>
        </div>
        <Field label={f.kind === 'restore' ? 'Text as a user types it (no tone marks)' : 'Original text'}><textarea className="input" rows={2} value={f.prompt} onChange={(e) => set('prompt', e.target.value)} required /></Field>
        <Field label="What Nuru produced"><textarea className="input" rows={2} value={f.output} onChange={(e) => set('output', e.target.value)} required /></Field>
        <Field label="Known correct answer (optional, hidden from reviewers)"><textarea className="input" rows={2} value={f.reference} onChange={(e) => set('reference', e.target.value)} /></Field>
        <button className="btn btn--deep">Add to queue</button>
      </form>
    </Card>
  );
}
