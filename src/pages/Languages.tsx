import { useMemo, useState } from 'react';
import { useData } from '../App';
import { api } from '../api';
import { Card, Drawer, Pill, Slider, Switch, useToast, pct, Seg } from '../ui';

const TIER_TEXT: Record<string, string> = {
  S: 'Studio recordings, commercial licence', 'S*': 'Studio recordings, open licence (switchable)', A: 'Many native speakers',
  B: 'Some native speech', text: 'Text only so far',
};

export default function Languages() {
  const { d, arg, go } = useData();
  const [q, setQ] = useState('');
  const [f, setF] = useState<'all' | 'live' | 'voice' | 'text' | 'restore'>('all');
  const [n, setN] = useState(50);
  const [open, setOpen] = useState<string | null>(arg || null);
  const ls = useMemo(() => Object.fromEntries(d.lang_settings.map((l: any) => [l.code, l])), [d.lang_settings]);
  const voicesBy = useMemo(() => {
    const m: Record<string, any[]> = {};
    for (const v of d.voices) (m[v.language] ||= []).push(v);
    return m;
  }, [d.voices]);
  const reviewBy = useMemo(() => {
    const m: Record<string, { open: number; done: number }> = {};
    for (const r of d.review) { const x = (m[r.language] ||= { open: 0, done: 0 }); x.open += Number(r.open); x.done += Number(r.done); }
    return m;
  }, [d.review]);

  const rows = useMemo(() => {
    const s = q.trim().toLowerCase();
    return (d.languages as any[])
      .filter((l) => f === 'all' || (f === 'live' && ls[l.code]?.live) || (f === 'voice' && (l.tier === 'S' || l.tier === 'S*')) || (f === 'text' && l.core) || (f === 'restore' && l.restorer))
      .filter((l) => !s || `${l.name} ${l.code} ${l.countries} ${l.family}`.toLowerCase().includes(s))
      .sort((a, b) => Number(!!ls[b.code]?.live) - Number(!!ls[a.code]?.live) || Number(b.core) - Number(a.core) || a.name.localeCompare(b.name));
  }, [d.languages, q, f, ls]);

  const lang = open ? d.languages.find((l: any) => l.code === open) : null;
  return (
    <>
      <div className="grid grid--stats">
        <button className="stat stat--btn" onClick={() => setF('live')}><span>Live in the app</span><b>{d.lang_settings.filter((l: any) => l.live).length}</b><small>switched on by you</small></button>
        <button className="stat stat--btn" onClick={() => setF('voice')}><span>Studio voice data</span><b>{d.languages.filter((l: any) => l.tier === 'S' || l.tier === 'S*').length}</b><small>ready for voice training</small></button>
        <button className="stat stat--btn" onClick={() => setF('text')}><span>Text engine</span><b>{d.languages.filter((l: any) => l.core).length}</b><small>detect, normalise, numbers</small></button>
        <button className="stat stat--btn" onClick={() => setF('restore')}><span>Tone restoration</span><b>{d.languages.filter((l: any) => l.restorer).length}</b><small>adds missing tone marks</small></button>
      </div>
      <Card title={`${rows.length} of ${d.languages.length} languages`} sub="Tap a language to control it: live switch, voice, review and training.">
        <input className="input" placeholder="Search name, code, country…" value={q} onChange={(e) => { setQ(e.target.value); setN(50); }} />
        <div style={{ margin: '12px 0 4px' }}>
          <Seg value={f} onChange={(v) => { setF(v); setN(50); }} options={[['all', 'All'], ['live', 'Live'], ['voice', 'Voice-ready'], ['text', 'Text engine'], ['restore', 'Tones']]} />
        </div>
        <div className="list">
          {rows.slice(0, n).map((l: any) => {
            const s = ls[l.code];
            const v = voicesBy[l.code] || [];
            const r = reviewBy[l.code];
            return (
              <button className="li li--btn" key={l.code} onClick={() => setOpen(l.code)}>
                <div className="li__main">
                  <div className="li__title">
                    {l.name} <span className="mono muted">{l.code}</span>
                    {s?.live && <Pill tone="mint">Live</Pill>}
                    {l.tier && l.tier !== 'text' && <Pill tone={l.tier.startsWith('S') ? 'deep' : ''} dot={false}>Tier {l.tier}</Pill>}
                  </div>
                  <div className="steps">
                    <span className={`step ${l.tier && l.tier !== 'text' ? 'ok' : ''}`}>Speech data</span>
                    <span className={`step ${l.core ? 'ok' : ''}`}>Text engine</span>
                    <span className={`step ${l.restorer ? 'ok' : ''}`}>Tones{l.restorer ? ` ${pct(l.restorer, 0)}` : ''}</span>
                    <span className={`step ${v.some((x) => ['trained', 'in_review', 'live'].includes(x.status)) ? 'ok' : v.length ? 'half' : ''}`}>Voice{v.length ? ` (${v.length})` : ''}</span>
                    <span className={`step ${r?.done ? 'ok' : r?.open ? 'half' : ''}`}>Reviewed</span>
                    <span className={`step ${s?.live ? 'ok' : ''}`}>Live</span>
                  </div>
                </div>
                <span className="li__go">›</span>
              </button>
            );
          })}
        </div>
        {rows.length > n && <button className="btn btn--block" style={{ marginTop: 8 }} onClick={() => setN(n + 100)}>Show more ({rows.length - n} left)</button>}
      </Card>
      {lang && <LangDrawer l={lang} s={ls[lang.code]} voices={voicesBy[lang.code] || []} review={reviewBy[lang.code]} onClose={() => setOpen(null)} goReview={() => go('review', lang.code)} />}
    </>
  );
}

function LangDrawer({ l, s, voices, review, onClose, goReview }: { l: any; s: any; voices: any[]; review?: { open: number; done: number }; onClose: () => void; goReview: () => void }) {
  const { d, reload, admin, go } = useData();
  const toast = useToast();
  const [acc, setAcc] = useState<number>(s?.benchmark_min ?? d.release.bench_min_restore ?? 0.9);
  const [notes, setNotes] = useState<string>(s?.notes ?? '');
  const models = d.models.filter((m: any) => m.language === l.code);
  const save = async (patch: Record<string, unknown>, msg: string) => {
    try { await api('/api/admin?action=lang', { body: { code: l.code, patch } }); await reload(); toast(msg); } catch (x) { toast((x as Error).message, 'err'); }
  };
  const job = async (kind: string, title: string) => {
    try { await api('/api/admin?action=job.create', { body: { kind, language: l.code, title, params: {} } }); await reload(); toast('Job queued. The engine picks it up on its next check.'); } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <Drawer title={`${l.name}`} sub={`${l.code} · ${[l.family, l.countries].filter(Boolean).join(' · ')}`} onClose={onClose}>
      <div className="ctl">
        <div className="ctl__row">
          <div><b>Live in the Zualingo app</b><span>Learners can pick this language and Nuru answers in it.</span></div>
          <Switch size="lg" on={!!s?.live} disabled={!admin} label="Live in the app" onChange={(v) => save({ live: v }, v ? `${l.name} is live` : `${l.name} is hidden`)} />
        </div>
        <div className="ctl__row">
          <div><b>Voice for this language</b><span>Turn off to show text only, without audio.</span></div>
          <Switch on={s?.voice_enabled ?? true} disabled={!admin} label="Voice enabled" onChange={(v) => save({ voice_enabled: v }, v ? 'Voice on' : 'Voice off')} />
        </div>
        <div className="ctl__row ctl__row--col">
          <div><b>Default voice</b><span>The voice learners hear first.</span></div>
          {voices.length ? (
            <select className="input" disabled={!admin} value={s?.default_voice ?? ''} onChange={(e) => save({ default_voice: e.target.value || null }, 'Default voice saved')}>
              <option value="">Automatic (best available)</option>
              {voices.map((v) => <option key={v.name} value={v.name}>{v.name} · {v.status}{v.enabled ? '' : ' (switched off)'}</option>)}
            </select>
          ) : <p className="sub">No voice yet. {l.tier && l.tier !== 'text' ? 'Queue a voice training job below.' : 'This language needs speech data first.'}</p>}
        </div>
        {d.numbers[l.code] && (
          <div className="ctl__row ctl__row--col">
            <div><b>Reading numbers aloud</b><span>The engine has a number reader for {l.name} ({d.numbers[l.code]}). “Reviewed” = native speakers checked it; only then does it read numbers in training data and speech.</span></div>
            <Seg value={s?.numbers ?? 'auto'} onChange={(v) => admin && save({ numbers: v === 'auto' ? null : v }, 'Number reading saved')}
              options={[['auto', 'Engine default'], ['off', 'Off'], ['draft', 'Draft'], ['reviewed', 'Reviewed']]} />
          </div>
        )}
        <div className="ctl__row ctl__row--col">
          <div><b>Benchmark threshold</b><span>Gate 4: the score a model for {l.name} must reach. Empty = the default from Release rules.</span></div>
          <Slider value={acc} min={0.5} max={1} step={0.01} onChange={setAcc} fmt={(v) => pct(v, 0)} />
          {admin && acc !== (s?.benchmark_min ?? d.release.bench_min_restore) && <div className="row">
            <button className="btn btn--sm btn--deep" onClick={() => save({ benchmark_min: acc }, 'Threshold saved')}>Save threshold</button>
            {s?.benchmark_min != null && <button className="btn btn--sm" onClick={() => save({ benchmark_min: null }, 'Using the default threshold')}>Use default</button>}
          </div>}
        </div>
      </div>

      <h4 className="dh">Data</h4>
      <div className="kv">
        <span>Speech tier</span><b>{l.tier ? `${l.tier} · ${TIER_TEXT[l.tier] || ''}` : '—'}</b>
        <span>Speech sources</span><b>{l.sources.length ? l.sources.join(', ') : '—'}</b>
        <span>Text engine</span><b>{l.core ? 'Yes' : 'Not yet'}</b>
        <span>Tone restoration</span><b>{l.restorer ? pct(l.restorer) + ' word accuracy' : 'Not yet'}</b>
      </div>

      <h4 className="dh">Native review</h4>
      <div className="spread">
        <p className="sub" style={{ margin: 0 }}>{review ? `${review.open} waiting · ${review.done} finished` : 'No review items yet.'}</p>
        <button className="btn btn--sm btn--mint" onClick={goReview}>Open review</button>
      </div>

      <h4 className="dh">Models</h4>
      {models.length ? models.map((m: any) => (
        <div className="li" key={m.name}>
          <div className="li__main"><div className="li__title">{m.name} <Pill tone={m.status === 'live' ? 'mint' : 'amber'}>{m.status}</Pill></div>
            <div className="li__meta">{m.gates.filter((g: any) => g.passed).length}/5 gates · {m.metric} {pct(m.value)}</div></div>
          <button className="btn btn--sm" onClick={() => go('models', m.name)}>Gates</button>
        </div>
      )) : <p className="sub">No models yet.</p>}

      {admin && (
        <>
          <h4 className="dh">Train</h4>
          <div className="row">
            <button className="btn btn--sm" disabled={!l.tier || l.tier === 'text'} onClick={() => job('voice', `Train ${l.name} voice`)}>Queue voice training</button>
            <button className="btn btn--sm" disabled={!l.core} onClick={() => job('restore', `Train ${l.name} tone restorer`)}>Queue tone restorer</button>
            <button className="btn btn--sm" onClick={() => job('eval', `Evaluate ${l.name}`)}>Queue evaluation</button>
          </div>
          <h4 className="dh">Notes</h4>
          <textarea className="input" rows={3} value={notes} onChange={(e) => setNotes(e.target.value)} placeholder="e.g. Need a Kumasi speaker for the Twi voice" />
          {notes !== (s?.notes ?? '') && <button className="btn btn--sm btn--deep" style={{ marginTop: 8 }} onClick={() => save({ notes }, 'Notes saved')}>Save notes</button>}
        </>
      )}
    </Drawer>
  );
}
