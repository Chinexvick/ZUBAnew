import { useCallback, useEffect, useMemo, useState } from 'react';
import { api, ago, ApiError } from './api';

type Page = 'overview' | 'sources' | 'keys' | 'languages' | 'models' | 'engine' | 'activity' | 'account';
const PAGES: { id: Page; label: string; icon: string }[] = [
  { id: 'overview', label: 'Overview', icon: 'M3 12l9-8 9 8M5 10v10h14V10' },
  { id: 'sources', label: 'Data & voices', icon: 'M4 6h16M4 12h16M4 18h10' },
  { id: 'keys', label: 'API keys', icon: 'M15 7a4 4 0 1 1-3.9 5H3v3h3v3h3v-3h2.1A4 4 0 0 1 15 7z' },
  { id: 'languages', label: 'Languages', icon: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18' },
  { id: 'models', label: 'Models', icon: 'M12 3l8 4.5v9L12 21l-8-4.5v-9L12 3zM12 12l8-4.5M12 12v9M12 12L4 7.5' },
  { id: 'engine', label: 'Engine access', icon: 'M8 9l-4 3 4 3M16 9l4 3-4 3M13 6l-2 12' },
  { id: 'activity', label: 'Activity log', icon: 'M12 7v5l3 2M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z' },
  { id: 'account', label: 'Account & security', icon: 'M12 3l7 3v6c0 4.5-3 7.5-7 9-4-1.5-7-4.5-7-9V6l7-3z' },
];

const Icon = ({ d }: { d: string }) => (
  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden>
    <path d={d} />
  </svg>
);

const POLICY_TEXT: Record<string, string> = {
  commercial: 'Only data and voices cleared for commercial use.',
  open: 'Commercial plus open-licence data waiting for review (default).',
  all: 'Everything, including non-commercial and unlicensed data.',
};

export default function App() {
  const [me, setMe] = useState<string | null | undefined>(undefined);
  useEffect(() => {
    api('/api/auth').then((r) => setMe(r.email)).catch(() => setMe(null));
  }, []);
  if (me === undefined) return <div className="empty" style={{ paddingTop: 120 }}>Loading…</div>;
  if (!me) return <Login onIn={setMe} />;
  return <Dashboard onOut={() => setMe(null)} />;
}

/* ============================== login ============================== */
function Login({ onIn }: { onIn: (e: string) => void }) {
  const [email, setEmail] = useState('');
  const [pw, setPw] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);
  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setErr('');
    try {
      const r = await api('/api/auth?action=login', { body: { email, password: pw } });
      setPw('');
      onIn(r.email);
    } catch (x) {
      setErr((x as Error).message);
    } finally {
      setBusy(false);
    }
  };
  return (
    <div className="login">
      <div className="login__art">
        <div className="brand" style={{ color: '#fff', padding: 0 }}>
          <img src="/favicon.svg" alt="" /> Nuru Admin
        </div>
        <div>
          <h1>Control room for the AI that understands Africa.</h1>
          <p className="hide-sm">Switch data and voices on or off, keep provider keys encrypted, and watch every change in a tamper-evident log.</p>
        </div>
        <p className="hide-sm" style={{ fontSize: 12, opacity: 0.7 }}>Zualingo · Nuru engine</p>
      </div>
      <div className="login__form">
        <form className="login__card" onSubmit={submit}>
          <h2>Sign in</h2>
          <p className="sub">Admins only.</p>
          {err && <div className="err">{err}</div>}
          <div className="field">
            <label className="label" htmlFor="em">Email</label>
            <input id="em" className="input" type="email" autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)} required />
          </div>
          <div className="field">
            <label className="label" htmlFor="pw">Password</label>
            <input id="pw" className="input" type="password" autoComplete="current-password" value={pw} onChange={(e) => setPw(e.target.value)} required />
          </div>
          <button className="btn btn--deep" style={{ width: '100%', padding: 12 }} disabled={busy}>
            {busy ? 'Signing in…' : 'Sign in'}
          </button>
          <div className="lock">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><rect x="5" y="11" width="14" height="10" rx="2" /><path d="M8 11V7a4 4 0 0 1 8 0v4" /></svg>
            Encrypted connection · 5 wrong tries locks sign-in for 15 minutes
          </div>
        </form>
      </div>
    </div>
  );
}

/* ============================== shell ============================== */
function Dashboard({ onOut }: { onOut: () => void }) {
  const [page, setPage] = useState<Page>(() => (location.hash.slice(1) as Page) || 'overview');
  const [open, setOpen] = useState(false);
  const [data, setData] = useState<any>(null);
  const [err, setErr] = useState('');
  const load = useCallback(async () => {
    try {
      setData(await api('/api/state'));
      setErr('');
    } catch (x) {
      if (x instanceof ApiError && x.status === 401) return onOut();
      setErr((x as Error).message);
    }
  }, [onOut]);
  useEffect(() => {
    load();
  }, [load]);
  useEffect(() => {
    if (PAGES.some((p) => p.id === page)) history.replaceState(null, '', `#${page}`);
    window.scrollTo(0, 0);
  }, [page]);
  const go = (p: Page) => {
    setPage(p);
    setOpen(false);
  };
  const logout = async () => {
    try {
      await api('/api/auth?action=logout', { body: {} });
    } finally {
      onOut();
    }
  };
  const title = PAGES.find((p) => p.id === page)?.label;
  return (
    <div className="shell">
      <aside className={`side ${open ? 'open' : ''}`}>
        <div className="brand">
          <img src="/favicon.svg" alt="" />
          <div>
            Nuru Admin<small>Engine control</small>
          </div>
        </div>
        {PAGES.map((p) => (
          <button key={p.id} className={`nav ${page === p.id ? 'on' : ''}`} onClick={() => go(p.id)}>
            <Icon d={p.icon} /> {p.label}
          </button>
        ))}
        <div className="side__foot">
          Signed in as<b>{data?.me?.email ?? '…'}</b>
          <button className="btn btn--sm" style={{ marginTop: 10, width: '100%' }} onClick={logout}>Sign out</button>
        </div>
      </aside>
      {open && <div className="side-veil" onClick={() => setOpen(false)} />}
      <div className="main">
        <div className="top">
          <div className="brand"><img src="/favicon.svg" alt="" /> Nuru Admin</div>
          <button className="icon-btn" aria-label="Menu" onClick={() => setOpen(true)}>
            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round"><path d="M4 7h16M4 12h16M4 17h16" /></svg>
          </button>
        </div>
        <div className="head">
          <h1>{title}</h1>
          {data && (
            <span className={`pill ${data.policy === 'all' ? 'pill--amber' : 'pill--mint'}`}>
              <i /> Policy: {data.policy}
            </span>
          )}
        </div>
        <div className="content">
          {err && <div className="err">{err} <button className="btn btn--sm" onClick={load}>Retry</button></div>}
          {!data ? (
            <div className="empty">Loading…</div>
          ) : (
            <>
              {page === 'overview' && <Overview d={data} go={go} />}
              {page === 'sources' && <Sources d={data} reload={load} />}
              {page === 'keys' && <Keys d={data} reload={load} />}
              {page === 'languages' && <Languages d={data} />}
              {page === 'models' && <Models d={data} />}
              {page === 'engine' && <Engine d={data} reload={load} />}
              {page === 'activity' && <Activity />}
              {page === 'account' && <Account d={data} reload={load} onOut={onOut} />}
            </>
          )}
        </div>
      </div>
    </div>
  );
}

/* ============================== shared bits ============================== */
function ReasonModal({ title, text, confirm, onClose, onDone }: { title: string; text: string; confirm: string; onClose: () => void; onDone: (reason: string) => Promise<void> }) {
  const [reason, setReason] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);
  return (
    <div className="veil" onClick={onClose}>
      <form
        className="modal"
        onClick={(e) => e.stopPropagation()}
        onSubmit={async (e) => {
          e.preventDefault();
          setBusy(true);
          try {
            await onDone(reason);
            onClose();
          } catch (x) {
            setErr((x as Error).message);
          } finally {
            setBusy(false);
          }
        }}
      >
        <h3>{title}</h3>
        <p>{text}</p>
        {err && <div className="err">{err}</div>}
        <div className="field">
          <label className="label" htmlFor="rs">Reason (saved in the activity log)</label>
          <textarea id="rs" className="input" rows={3} value={reason} onChange={(e) => setReason(e.target.value)} required autoFocus placeholder="e.g. Lawyer cleared NaijaVoices for internal training" />
        </div>
        <div className="row">
          <button type="button" className="btn" onClick={onClose}>Cancel</button>
          <button className="btn btn--deep" disabled={busy || !reason.trim()}>{busy ? 'Saving…' : confirm}</button>
        </div>
      </form>
    </div>
  );
}

const State = ({ on }: { on: boolean }) => (
  <span className={`pill ${on ? 'pill--mint' : 'pill--off'}`}>
    <i /> {on ? 'On' : 'Off'}
  </span>
);

function Licence({ l }: { l: string }) {
  const m: Record<string, [string, string]> = {
    yes: ['Commercial OK', 'pill--mint'],
    review: ['Needs review', 'pill--amber'],
    'per-language': ['Varies by language', 'pill--amber'],
    no: ['Non-commercial', 'pill--red'],
  };
  const [t, c] = m[l] || [l, ''];
  return <span className={`pill ${c}`}>{t}</span>;
}

/* ============================== overview ============================== */
function Overview({ d, go }: { d: any; go: (p: Page) => void }) {
  const langs = d.languages as any[];
  const speech = langs.filter((l) => l.tier && l.tier !== 'text');
  const tiers = (t: string) => speech.filter((l) => l.tier === t).length;
  const srcOn = d.sources.filter((s: any) => s.enabled).length;
  const keys = d.providers.filter((p: any) => p.configured).length;
  const tokens = d.tokens.filter((t: any) => !t.revoked_at).length;
  return (
    <>
      <div className="hero">
        <h2>Nuru engine control</h2>
        <p>
          {speech.length} African languages with native speech found, {langs.filter((l) => l.core).length} in the text engine. Policy is <b>{d.policy}</b>: {POLICY_TEXT[d.policy]}
        </p>
        <div className="row">
          <button className="btn btn--mint" onClick={() => go('sources')}>Manage data & voices</button>
          <button className="btn btn--ghost-light" onClick={() => go('keys')}>Add API keys</button>
        </div>
      </div>
      <div className="grid grid--stats">
        <div className="stat"><span>Languages with speech</span><b>{speech.length}</b><small>S {tiers('S')} · S* {tiers('S*')} · A {tiers('A')} · B {tiers('B')}</small></div>
        <div className="stat"><span>Text engine languages</span><b>{langs.filter((l) => l.core).length}</b><small>{langs.filter((l) => l.restorer).length} with tone restoration</small></div>
        <div className="stat"><span>Data sources on</span><b>{srcOn}/{d.sources.length}</b><small>{d.sources.filter((s: any) => s.manual).length} switched by hand</small></div>
        <div className="stat"><span>Provider keys</span><b>{keys}/{d.providers.length}</b><small>{tokens} active engine token{tokens === 1 ? '' : 's'}</small></div>
      </div>
      <div className="grid grid--2">
        <div className="card">
          <div className="card__head"><div><h2>Next steps</h2><p>What the engine is waiting on.</p></div></div>
          <div className="list">
            {[
              [keys === 0, 'Add provider API keys', 'Lelapa, Sunbird, Google, Hugging Face, 9jaLingo', 'keys'],
              [tokens === 0, 'Create an engine token for Colab', 'Lets training pull live switches and keys', 'engine'],
              [true, 'Find two native Yoruba reviewers', 'restore-v1-wiki/yor is blocked at gate 2', 'models'],
              [true, 'Run the first GPU voice training', 'Twi first: twi-kumasi-warm, 129 min ready', 'models'],
            ]
              .filter((x) => x[0])
              .map(([, t, m, p]) => (
                <div className="li" key={t as string}>
                  <div className="li__main"><div className="li__title">{t as string}</div><div className="li__meta">{m as string}</div></div>
                  <button className="btn btn--sm" onClick={() => go(p as Page)}>Open</button>
                </div>
              ))}
          </div>
        </div>
        <div className="card">
          <div className="card__head"><div><h2>Recent activity</h2></div><button className="btn btn--sm" onClick={() => go('activity')}>View all</button></div>
          <div className="list">
            {d.recent.map((r: any) => (
              <div className="li" key={r.id}>
                <div className="li__main"><div className="li__title">{r.action}</div><div className="li__meta">{r.actor}{r.target ? ` · ${r.target}` : ''}</div></div>
                <span className="li__meta">{ago(r.at)}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </>
  );
}

/* ============================== data & voices ============================== */
function Sources({ d, reload }: { d: any; reload: () => Promise<void> }) {
  const [modal, setModal] = useState<null | { title: string; text: string; confirm: string; run: (r: string) => Promise<void> }>(null);
  const [kind, setKind] = useState<'all' | 'speech' | 'text' | 'provider'>('all');
  const setPolicy = (level: string) =>
    setModal({
      title: `Change policy to “${level}”?`,
      text: POLICY_TEXT[level] + ' Applies to every source and voice that is not switched by hand.',
      confirm: 'Change policy',
      run: async (reason) => {
        await api('/api/admin?action=policy', { body: { level, reason } });
        await reload();
      },
    });
  const flip = (k: 'source' | 'item', name: string, enabled: boolean | null) =>
    setModal({
      title: enabled === null ? `Return ${name} to policy?` : `Switch ${name} ${enabled ? 'on' : 'off'}?`,
      text: enabled === null ? 'The data policy will decide again.' : enabled ? 'The engine will be allowed to train on and serve this.' : 'The engine will stop using this for training and serving.',
      confirm: enabled === null ? 'Use policy' : enabled ? 'Switch on' : 'Switch off',
      run: async (reason) => {
        await api('/api/admin?action=switch', { body: { kind: k, name, enabled, reason } });
        await reload();
      },
    });
  const Tri = ({ k, x }: { k: 'source' | 'item'; x: any }) => {
    const cur = x.manual ? (x.enabled ? 'on' : 'off') : 'auto';
    return (
      <div className="seg" role="group" aria-label={`Switch for ${x.name}`}>
        <button className={cur === 'auto' ? 'on' : ''} onClick={() => cur !== 'auto' && flip(k, x.name, null)}>Policy</button>
        <button className={cur === 'on' ? 'on is-on' : ''} onClick={() => cur !== 'on' && flip(k, x.name, true)}>On</button>
        <button className={cur === 'off' ? 'on is-off' : ''} onClick={() => cur !== 'off' && flip(k, x.name, false)}>Off</button>
      </div>
    );
  };
  const list = d.sources.filter((s: any) => kind === 'all' || s.kind === kind);
  return (
    <>
      <div className="card">
        <div className="card__head">
          <div><h2>Data policy</h2><p>The default rule. Anything you switch by hand below overrides it.</p></div>
        </div>
        <div className="seg">
          {Object.keys(d.levels).map((l) => (
            <button key={l} className={d.policy === l ? 'on is-on' : ''} onClick={() => d.policy !== l && setPolicy(l)}>
              {l === 'commercial' ? 'Commercial only' : l === 'open' ? 'Open (default)' : 'Everything'}
            </button>
          ))}
        </div>
        <p className="sub" style={{ marginTop: 10 }}>{POLICY_TEXT[d.policy]}</p>
      </div>

      <div className="card">
        <div className="card__head">
          <div><h2>Data sources</h2><p>Recordings and text the engine trains on, and external providers it calls.</p></div>
        </div>
        <div className="chips" style={{ marginBottom: 8 }}>
          {(['all', 'speech', 'text', 'provider'] as const).map((k) => (
            <button key={k} className={`chip ${kind === k ? 'on' : ''}`} onClick={() => setKind(k)}>{k === 'all' ? 'All' : k[0].toUpperCase() + k.slice(1)}</button>
          ))}
        </div>
        <div className="list">
          {list.map((s: any) => (
            <div className="li" key={s.name}>
              <div className="li__main">
                <div className="li__title">{s.description} <State on={s.enabled} /></div>
                <div className="li__meta"><span className="mono">{s.name}</span> · {s.kind} · <Licence l={s.licence} /></div>
                <div className="li__why">{s.why}{s.reason ? ` — “${s.reason}” (${s.updated_by}, ${ago(s.updated_at)})` : ''}</div>
              </div>
              <Tri k="source" x={s} />
            </div>
          ))}
        </div>
      </div>

      <div className="card">
        <div className="card__head"><div><h2>Voices & models</h2><p>Switch one voice without touching its whole source.</p></div></div>
        <div className="list">
          {d.items.map((i: any) => (
            <div className="li" key={i.name}>
              <div className="li__main">
                <div className="li__title">{i.name.replace('voice:', '')} <State on={i.enabled} /></div>
                <div className="li__meta">{i.language} · from <span className="mono">{i.source}</span> · <Licence l={i.licence} /></div>
                <div className="li__why">{i.note} · {i.why}</div>
              </div>
              <Tri k="item" x={i} />
            </div>
          ))}
        </div>
        <p className="sub">New voices appear here automatically after training.</p>
      </div>
      {modal && <ReasonModal {...modal} onClose={() => setModal(null)} onDone={modal.run} />}
    </>
  );
}

/* ============================== API keys ============================== */
function Keys({ d, reload }: { d: any; reload: () => Promise<void> }) {
  const [edit, setEdit] = useState<any>(null);
  const [del, setDel] = useState<any>(null);
  return (
    <>
      <div className="card">
        <div className="card__head">
          <div>
            <h2>Provider API keys</h2>
            <p>Keys are encrypted (AES-256-GCM) on the server and can never be read back here. Only the last 4 characters are shown.</p>
          </div>
        </div>
        <div className="list">
          {d.providers.map((p: any) => (
            <div className="li" key={p.id}>
              <div className="li__main">
                <div className="li__title">
                  {p.label}
                  {p.configured ? <span className="pill pill--mint"><i /> Key set ···{p.last4}</span> : <span className="pill pill--off"><i /> No key</span>}
                  {p.id === '9jalingo' && !p.enabled && <span className="pill pill--red"><i /> Switched off</span>}
                </div>
                <div className="li__meta">{p.does} · {p.languages}</div>
                <div className="li__why">
                  <span className="mono">{p.env}</span>
                  {p.configured && ` · set ${ago(p.set_at)} by ${p.set_by}`} ·{' '}
                  <a href={p.url} target="_blank" rel="noreferrer noopener">Get a key ↗</a>
                </div>
              </div>
              <div className="row">
                <button className="btn btn--sm btn--mint" onClick={() => setEdit(p)}>{p.configured ? 'Replace' : 'Add key'}</button>
                {p.configured && <button className="btn btn--sm btn--danger" onClick={() => setDel(p)}>Remove</button>}
              </div>
            </div>
          ))}
        </div>
      </div>
      {edit && <KeyModal p={edit} onClose={() => setEdit(null)} reload={reload} />}
      {del && (
        <div className="veil" onClick={() => setDel(null)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <h3>Remove the {del.label} key?</h3>
            <p>The engine stops using {del.label} on its next config pull.</p>
            <div className="row">
              <button className="btn" onClick={() => setDel(null)}>Cancel</button>
              <button
                className="btn btn--deep"
                onClick={async () => {
                  await api('/api/admin?action=key.delete', { body: { provider: del.id } });
                  setDel(null);
                  reload();
                }}
              >Remove</button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}

function KeyModal({ p, onClose, reload }: { p: any; onClose: () => void; reload: () => Promise<void> }) {
  const [key, setKey] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);
  return (
    <div className="veil" onClick={onClose}>
      <form
        className="modal"
        onClick={(e) => e.stopPropagation()}
        onSubmit={async (e) => {
          e.preventDefault();
          setBusy(true);
          try {
            await api('/api/admin?action=key.set', { body: { provider: p.id, key } });
            setKey('');
            await reload();
            onClose();
          } catch (x) {
            setErr((x as Error).message);
          } finally {
            setBusy(false);
          }
        }}
      >
        <h3>{p.configured ? 'Replace' : 'Add'} {p.label} key</h3>
        <p>Paste the key from your {p.label} dashboard. It is encrypted before it is stored and is never shown again.</p>
        {err && <div className="err">{err}</div>}
        <div className="field">
          <label className="label" htmlFor="k">API key</label>
          <input id="k" className="input mono" type="password" autoComplete="off" spellCheck={false} value={key} onChange={(e) => setKey(e.target.value)} required autoFocus />
        </div>
        <div className="row">
          <button type="button" className="btn" onClick={onClose}>Cancel</button>
          <button className="btn btn--deep" disabled={busy || key.trim().length < 8}>{busy ? 'Encrypting…' : 'Save key'}</button>
        </div>
      </form>
    </div>
  );
}

/* ============================== languages ============================== */
function Languages({ d }: { d: any }) {
  const [q, setQ] = useState('');
  const [tier, setTier] = useState('all');
  const [n, setN] = useState(60);
  const TIERS = [
    ['all', 'All'], ['S', 'S · studio, commercial'], ['S*', 'S* · studio, switchable'], ['A', 'A · many speakers'], ['B', 'B · some speech'], ['text', 'Text only'],
  ];
  const rows = useMemo(() => {
    const s = q.trim().toLowerCase();
    return (d.languages as any[])
      .filter((l) => tier === 'all' || l.tier === tier)
      .filter((l) => !s || `${l.name} ${l.code} ${l.countries} ${l.family}`.toLowerCase().includes(s))
      .sort((a, b) => (b.core ? 1 : 0) - (a.core ? 1 : 0) || a.name.localeCompare(b.name));
  }, [d.languages, q, tier]);
  return (
    <div className="card">
      <div className="card__head">
        <div><h2>{d.languages.length} languages</h2><p>Every language Nuru has native speech or text data for.</p></div>
      </div>
      <input className="input" placeholder="Search name, code, country…" value={q} onChange={(e) => { setQ(e.target.value); setN(60); }} />
      <div className="chips" style={{ margin: '12px 0 4px' }}>
        {TIERS.map(([k, t]) => (
          <button key={k} className={`chip ${tier === k ? 'on' : ''}`} onClick={() => { setTier(k); setN(60); }}>{t}</button>
        ))}
      </div>
      <div className="list">
        {rows.slice(0, n).map((l: any) => (
          <div className="li" key={l.code}>
            <div className="li__main">
              <div className="li__title">
                {l.name} <span className="mono" style={{ color: 'var(--muted)' }}>{l.code}</span>
                {l.tier && l.tier !== 'text' && <span className={`pill ${l.tier.startsWith('S') ? 'pill--mint' : ''}`}>Tier {l.tier}</span>}
                {l.core && <span className="pill">Text engine</span>}
                {l.restorer && <span className="pill pill--mint">Tones {Math.round(l.restorer * 1000) / 10}%</span>}
              </div>
              <div className="li__meta">{[l.family, l.countries].filter(Boolean).join(' · ')}{l.sources.length ? ` · ${l.sources.join(', ')}` : ''}</div>
            </div>
          </div>
        ))}
        {!rows.length && <div className="empty"><b>No match</b>Try another name or code.</div>}
      </div>
      {rows.length > n && <button className="btn" style={{ width: '100%', marginTop: 8 }} onClick={() => setN(n + 100)}>Show more ({rows.length - n} left)</button>}
    </div>
  );
}

/* ============================== models ============================== */
function Models({ d }: { d: any }) {
  return (
    <div className="card">
      <div className="card__head"><div><h2>Trained models</h2><p>Measured on held-out test data. Release needs 5 gates and 2 human approvers.</p></div></div>
      <div className="list">
        {d.models.map((m: any) => (
          <div className="li" key={m.name}>
            <div className="li__main">
              <div className="li__title">{m.task} · {m.language} <span className={`pill ${m.status === 'in use' ? 'pill--mint' : 'pill--amber'}`}><i /> {m.status}</span></div>
              <div className="li__meta mono">{m.name}</div>
            </div>
            <div className="row" style={{ width: 'auto' }}>
              <div className="bar"><i style={{ width: `${m.value * 100}%` }} /></div>
              <span style={{ fontWeight: 600, minWidth: 54, textAlign: 'right' }}>{(m.value * 100).toFixed(1)}%</span>
            </div>
          </div>
        ))}
      </div>
      <p className="sub">Next: voice models train on the GPU (Colab notebook, Twi first). They appear under Data & voices when ready.</p>
    </div>
  );
}

/* ============================== engine access ============================== */
function Engine({ d, reload }: { d: any; reload: () => Promise<void> }) {
  const [label, setLabel] = useState('Colab GPU');
  const [scope, setScope] = useState<'switches' | 'switches+keys'>('switches+keys');
  const [fresh, setFresh] = useState('');
  const [err, setErr] = useState('');
  const [copied, setCopied] = useState(false);
  const origin = location.origin;
  return (
    <>
      <div className="card">
        <div className="card__head"><div><h2>Engine tokens</h2><p>The Nuru engine uses a token to pull live switches (and, if allowed, API keys) from this dashboard.</p></div></div>
        {err && <div className="err">{err}</div>}
        {fresh ? (
          <div className="ok">
            <b>Copy this token now. It will not be shown again.</b>
            <div className="secret mono" style={{ marginTop: 8 }}>
              <span style={{ flex: 1 }}>{fresh}</span>
              <button className="btn btn--sm" onClick={() => { navigator.clipboard.writeText(fresh); setCopied(true); }}>{copied ? 'Copied' : 'Copy'}</button>
            </div>
            <p className="sub">Put it in Colab Secrets as <span className="mono">NURU_ENGINE_TOKEN</span>. Never paste it in a chat or commit it.</p>
            <button className="btn btn--sm" onClick={() => { setFresh(''); setCopied(false); }}>Done</button>
          </div>
        ) : (
          <form
            className="row"
            onSubmit={async (e) => {
              e.preventDefault();
              setErr('');
              try {
                const r = await api('/api/admin?action=token.create', { body: { label, scope } });
                setFresh(r.token);
                reload();
              } catch (x) {
                setErr((x as Error).message);
              }
            }}
          >
            <input className="input" style={{ flex: '1 1 180px' }} value={label} onChange={(e) => setLabel(e.target.value)} placeholder="Token name" required />
            <div className="seg">
              <button type="button" className={scope === 'switches' ? 'on is-on' : ''} onClick={() => setScope('switches')}>Switches only</button>
              <button type="button" className={scope === 'switches+keys' ? 'on is-on' : ''} onClick={() => setScope('switches+keys')}>Switches + API keys</button>
            </div>
            <button className="btn btn--deep">Create token</button>
          </form>
        )}
        <div className="list" style={{ marginTop: 12 }}>
          {d.tokens.map((t: any) => (
            <div className="li" key={t.id}>
              <div className="li__main">
                <div className="li__title">{t.label} {t.revoked_at ? <span className="pill pill--off"><i /> Revoked</span> : <span className="pill pill--mint"><i /> Active</span>}</div>
                <div className="li__meta"><span className="mono">{t.prefix}…</span> · {t.scope} · created {ago(t.created_at)} · last used {ago(t.last_used)}</div>
              </div>
              {!t.revoked_at && (
                <button className="btn btn--sm btn--danger" onClick={async () => { await api('/api/admin?action=token.revoke', { body: { id: t.id } }); reload(); }}>Revoke</button>
              )}
            </div>
          ))}
          {!d.tokens.length && <div className="empty"><b>No tokens yet</b>Create one for the Colab notebook.</div>}
        </div>
      </div>
      <div className="card">
        <div className="card__head"><div><h2>Connect the engine</h2><p>Set these two values where Nuru runs (Colab Secrets or the server's secret settings).</p></div></div>
        <div className="code">{`NURU_ADMIN_URL=${origin}
NURU_ENGINE_TOKEN=nuru_eng_…   # from above

# the engine then reads live switches automatically:
GET ${origin}/api/engine/config
Authorization: Bearer $NURU_ENGINE_TOKEN`}</div>
      </div>
    </>
  );
}

/* ============================== activity ============================== */
function Activity() {
  const [rows, setRows] = useState<any[]>([]);
  const [more, setMore] = useState(true);
  const [check, setCheck] = useState<any>(null);
  const load = async (before?: number) => {
    const r = await api(`/api/audit${before ? `?before=${before}` : ''}`);
    setRows((x) => (before ? [...x, ...r.rows] : r.rows));
    setMore(r.rows.length === 50);
  };
  useEffect(() => {
    load();
  }, []);
  return (
    <div className="card">
      <div className="card__head">
        <div><h2>Activity log</h2><p>Every sign-in and change. Append-only and hash-chained: edits or deletions are detectable.</p></div>
        <button className="btn btn--sm" onClick={async () => setCheck(await api('/api/audit?verify=1'))}>Verify chain</button>
      </div>
      {check && (check.ok ? <div className="ok">Chain intact · {check.checked} entries checked.</div> : <div className="err">Chain broken at entry #{check.broken_at}.</div>)}
      <div className="list">
        {rows.map((r) => (
          <div className="li" key={r.id}>
            <div className="li__main">
              <div className="li__title">{r.action} {r.target && <span className="mono" style={{ color: 'var(--muted)' }}>{r.target}</span>}</div>
              <div className="li__meta">{r.actor} · {new Date(r.at).toLocaleString()}</div>
              {r.detail && Object.keys(r.detail).length > 0 && <div className="li__why mono">{JSON.stringify(r.detail)}</div>}
            </div>
            <span className="li__why mono" title={r.hash}>#{r.id} · {r.hash.slice(0, 8)}</span>
          </div>
        ))}
      </div>
      {more && rows.length > 0 && <button className="btn" style={{ width: '100%', marginTop: 8 }} onClick={() => load(rows[rows.length - 1].id)}>Load older</button>}
    </div>
  );
}

/* ============================== account ============================== */
function Account({ d, reload, onOut }: { d: any; reload: () => Promise<void>; onOut: () => void }) {
  const [cur, setCur] = useState('');
  const [next, setNext] = useState('');
  const [msg, setMsg] = useState<[string, string] | null>(null);
  return (
    <div className="grid grid--2">
      <div className="card">
        <div className="card__head"><div><h2>Change password</h2><p>At least 14 characters with upper case, lower case and a number. Other devices are signed out.</p></div></div>
        {msg && <div className={msg[0]}>{msg[1]}</div>}
        <form
          onSubmit={async (e) => {
            e.preventDefault();
            try {
              await api('/api/auth?action=password', { body: { current: cur, next } });
              setCur('');
              setNext('');
              setMsg(['ok', 'Password changed.']);
              reload();
            } catch (x) {
              setMsg(['err', (x as Error).message]);
            }
          }}
        >
          <div className="field"><label className="label" htmlFor="c">Current password</label><input id="c" className="input" type="password" autoComplete="current-password" value={cur} onChange={(e) => setCur(e.target.value)} required /></div>
          <div className="field"><label className="label" htmlFor="n">New password</label><input id="n" className="input" type="password" autoComplete="new-password" value={next} onChange={(e) => setNext(e.target.value)} required minLength={14} /></div>
          <button className="btn btn--deep">Update password</button>
        </form>
      </div>
      <div className="card">
        <div className="card__head">
          <div><h2>Signed-in devices</h2><p>Sessions end after 12 hours, or 60 minutes without activity.</p></div>
        </div>
        <div className="list">
          {d.sessions.map((s: any, i: number) => (
            <div className="li" key={i}>
              <div className="li__main">
                <div className="li__title">{s.ua?.match(/(Android|iPhone|iPad|Windows|Mac OS X|Linux)/)?.[0] || 'Device'} {s.current && <span className="pill pill--mint"><i /> This device</span>}</div>
                <div className="li__meta">IP {s.ip} · active {ago(s.last_seen)}</div>
              </div>
            </div>
          ))}
        </div>
        <div className="row" style={{ marginTop: 10 }}>
          <button className="btn btn--sm" onClick={async () => { await api('/api/auth?action=logout-others', { body: {} }); reload(); }}>Sign out other devices</button>
          <button className="btn btn--sm btn--danger" onClick={async () => { await api('/api/auth?action=logout', { body: {} }); onOut(); }}>Sign out</button>
        </div>
      </div>
    </div>
  );
}
