import { createContext, useCallback, useContext, useEffect, useState } from 'react';
import { api, ApiError } from './api';
import { Icon, ToastHost } from './ui';
import Overview from './pages/Overview';
import Languages from './pages/Languages';
import Sources from './pages/Sources';
import Voices from './pages/Voices';
import Review from './pages/Review';
import Team from './pages/Team';
import Models from './pages/Models';
import Training from './pages/Training';
import Routing from './pages/Routing';
import Keys from './pages/Keys';
import Features from './pages/Features';
import Engine from './pages/Engine';
import Activity from './pages/Activity';
import Account from './pages/Account';
import EngineSettings from './pages/EngineSettings';
import Clients from './pages/Clients';

export type Page = 'overview' | 'languages' | 'sources' | 'voices' | 'review' | 'team' | 'models' | 'training' | 'routing' | 'keys' | 'features' | 'engine' | 'activity' | 'account' | 'settings' | 'clients';
type Me = { email: string; name: string; role: 'admin' | 'reviewer' | 'viewer'; languages: string[]; native_of: string[]; totp: boolean };

const NAV: { group: string; items: { id: Page; label: string; icon: string; roles?: Me['role'][] }[] }[] = [
  { group: 'Control', items: [
    { id: 'overview', label: 'Overview', icon: 'home' },
    { id: 'languages', label: 'Languages', icon: 'globe' },
    { id: 'sources', label: 'Data sources', icon: 'db' },
    { id: 'voices', label: 'Voices', icon: 'mic' },
  ] },
  { group: 'Quality', items: [
    { id: 'review', label: 'Native review', icon: 'check', roles: ['admin', 'reviewer', 'viewer'] },
    { id: 'team', label: 'Reviewers & team', icon: 'users' },
    { id: 'models', label: 'Models & releases', icon: 'box' },
  ] },
  { group: 'Engine', items: [
    { id: 'training', label: 'Training jobs', icon: 'cpu' },
    { id: 'settings', label: 'Engine settings', icon: 'sliders' },
    { id: 'routing', label: 'Routing', icon: 'route' },
    { id: 'keys', label: 'API keys', icon: 'key' },
    { id: 'engine', label: 'Engine connection', icon: 'plug' },
  ] },
  { group: 'Platform', items: [
    { id: 'features', label: 'App & API switches', icon: 'plug' },
    { id: 'clients', label: 'API clients', icon: 'key' },
    { id: 'activity', label: 'Activity log', icon: 'clock' },
    { id: 'account', label: 'Account & security', icon: 'shield', roles: ['admin', 'reviewer', 'viewer'] },
  ] },
];

type Ctx = { d: any; me: Me; reload: () => Promise<void>; go: (p: Page, arg?: string) => void; admin: boolean; arg: string };
const DataCtx = createContext<Ctx>(null as unknown as Ctx);
export const useData = () => useContext(DataCtx);

export default function App() {
  const [me, setMe] = useState<Me | null | undefined>(undefined);
  const invite = new URLSearchParams(location.search).get('invite');
  const check = useCallback(() => api<Me>('/api/auth').then(setMe).catch(() => setMe(null)), []);
  useEffect(() => {
    if (!invite) check();
  }, [check, invite]);
  return (
    <ToastHost>
      {invite ? <Invite token={invite} /> : me === undefined ? <div className="empty" style={{ paddingTop: 120 }}>Loading…</div> : !me ? <Login onIn={check} /> : <Shell me={me} onOut={() => setMe(null)} />}
    </ToastHost>
  );
}

/* ============================== sign in ============================== */
function AuthFrame({ children }: { children: React.ReactNode }) {
  return (
    <div className="login">
      <div className="login__art">
        <div className="brand" style={{ color: '#fff', padding: 0 }}><img src="/favicon.svg" alt="" /> Nuru Admin</div>
        <div>
          <h1>Control room for the AI that understands Africa.</h1>
          <p className="hide-sm">Languages, voices, native review, releases, training and every switch in one place. Every change is logged.</p>
        </div>
        <p className="hide-sm" style={{ fontSize: 12, opacity: 0.7 }}>Zualingo · Nuru engine</p>
      </div>
      <div className="login__form"><div className="login__card">{children}</div></div>
    </div>
  );
}

function Login({ onIn }: { onIn: () => void }) {
  const [email, setEmail] = useState('');
  const [pw, setPw] = useState('');
  const [code, setCode] = useState('');
  const [needCode, setNeedCode] = useState(false);
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);
  const submit = async (e: React.FormEvent) => {
    e.preventDefault(); setBusy(true); setErr('');
    try {
      await api('/api/auth?action=login', { body: { email, password: pw, code: needCode ? code : undefined } });
      setPw(''); onIn();
    } catch (x) {
      const m = (x as Error).message;
      if (/6-digit|code/.test(m)) setNeedCode(true);
      if (!(needCode === false && /6-digit/.test(m))) setErr(m);
    } finally { setBusy(false); }
  };
  return (
    <AuthFrame>
      <form onSubmit={submit}>
        <h2>Sign in</h2>
        <p className="sub">Admins, reviewers and viewers.</p>
        {err && <div className="err">{err}</div>}
        {!needCode ? (
          <>
            <label className="field"><span className="label">Email</span><input className="input" type="email" autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)} required /></label>
            <label className="field"><span className="label">Password</span><input className="input" type="password" autoComplete="current-password" value={pw} onChange={(e) => setPw(e.target.value)} required /></label>
          </>
        ) : (
          <label className="field"><span className="label">6-digit code from your authenticator app</span>
            <input className="input mono" inputMode="numeric" autoComplete="one-time-code" maxLength={6} value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))} autoFocus required />
          </label>
        )}
        <button className="btn btn--deep btn--block" disabled={busy}>{busy ? 'Checking…' : needCode ? 'Verify' : 'Sign in'}</button>
        <div className="lock"><Icon n="shield" size={14} /> Encrypted · 5 wrong tries locks sign-in for 15 minutes</div>
      </form>
    </AuthFrame>
  );
}

function Invite({ token }: { token: string }) {
  const [info, setInfo] = useState<any>(null);
  const [err, setErr] = useState('');
  const [pw, setPw] = useState('');
  const [pw2, setPw2] = useState('');
  const [done, setDone] = useState(false);
  useEffect(() => {
    api(`/api/auth?action=invite&token=${encodeURIComponent(token)}`).then(setInfo).catch((x) => setErr(x.message));
  }, [token]);
  return (
    <AuthFrame>
      {done ? (
        <><h2>You're all set</h2><p className="sub">Sign in with your email and new password.</p><a className="btn btn--deep btn--block" href="/">Go to sign in</a></>
      ) : err && !info ? (
        <><h2>Invitation</h2><div className="err">{err}</div></>
      ) : !info ? <p className="sub">Checking your invitation…</p> : (
        <form onSubmit={async (e) => {
          e.preventDefault(); setErr('');
          if (pw !== pw2) return setErr('The two passwords are not the same.');
          try { await api('/api/auth?action=setup', { body: { token, password: pw } }); history.replaceState(null, '', '/'); setDone(true); } catch (x) { setErr((x as Error).message); }
        }}>
          <h2>Welcome{info.name ? `, ${info.name}` : ''}</h2>
          <p className="sub">You've been invited as <b>{info.role}</b> ({info.email}). Choose a password to finish.</p>
          {err && <div className="err">{err}</div>}
          <label className="field"><span className="label">New password</span><input className="input" type="password" autoComplete="new-password" value={pw} onChange={(e) => setPw(e.target.value)} minLength={14} required /></label>
          <label className="field"><span className="label">Type it again</span><input className="input" type="password" autoComplete="new-password" value={pw2} onChange={(e) => setPw2(e.target.value)} required /></label>
          <p className="hint">At least 14 characters with upper case, lower case and a number.</p>
          <button className="btn btn--deep btn--block">Create my account</button>
        </form>
      )}
    </AuthFrame>
  );
}

/* ============================== shell ============================== */
function Shell({ me, onOut }: { me: Me; onOut: () => void }) {
  const reviewer = me.role === 'reviewer';
  const allowed = (id: Page) => (reviewer ? id === 'review' || id === 'account' : true);
  const start = (): [Page, string] => {
    const [p, a = ''] = location.hash.slice(1).split('/');
    const page = (p as Page) || (reviewer ? 'review' : 'overview');
    return [allowed(page) ? page : reviewer ? 'review' : 'overview', decodeURIComponent(a)];
  };
  const [[page, arg], setPage] = useState<[Page, string]>(start);
  const [open, setOpen] = useState(false);
  const [d, setD] = useState<any>(reviewer ? {} : null);
  const [err, setErr] = useState('');
  const load = useCallback(async () => {
    if (reviewer) return;
    try { setD(await api('/api/state')); setErr(''); } catch (x) {
      if (x instanceof ApiError && x.status === 401) return onOut();
      setErr((x as Error).message);
    }
  }, [onOut, reviewer]);
  useEffect(() => { load(); }, [load]);
  useEffect(() => {
    history.replaceState(null, '', `#${page}${arg ? `/${encodeURIComponent(arg)}` : ''}`);
    window.scrollTo(0, 0);
  }, [page, arg]);
  useEffect(() => {
    const t = setInterval(() => { if (!document.hidden) load(); }, 60000);
    return () => clearInterval(t);
  }, [load]);
  const go = (p: Page, a = '') => { if (allowed(p)) { setPage([p, a]); setOpen(false); } };
  const logout = async () => { try { await api('/api/auth?action=logout', { body: {} }); } finally { onOut(); } };
  const label = NAV.flatMap((g) => g.items).find((i) => i.id === page)?.label;
  const pending = d?.review?.reduce?.((n: number, r: any) => n + Number(r.open || 0), 0) || 0;
  const engineOnline = d?.tokens?.some?.((t: any) => !t.revoked_at && t.heartbeat_at && Date.now() - new Date(t.heartbeat_at).getTime() < 3 * 60000);

  return (
    <DataCtx.Provider value={{ d, me, reload: load, go, admin: me.role === 'admin', arg }}>
      <div className="shell">
        <aside className={`side ${open ? 'open' : ''}`}>
          <div className="brand"><img src="/favicon.svg" alt="" /><div>Nuru Admin<small>Engine control</small></div></div>
          <nav className="side__nav">
            {NAV.map((g) => {
              const items = g.items.filter((i) => allowed(i.id));
              if (!items.length) return null;
              return (
                <div key={g.group} className="navgroup">
                  {!reviewer && <div className="navgroup__label">{g.group}</div>}
                  {items.map((i) => (
                    <button key={i.id} className={`nav ${page === i.id ? 'on' : ''}`} onClick={() => go(i.id)}>
                      <Icon n={i.icon} /> <span>{i.label}</span>
                      {i.id === 'review' && pending > 0 && <em className="badge">{pending}</em>}
                      {i.id === 'engine' && d && <em className={`dot ${engineOnline ? 'dot--on' : ''}`} />}
                    </button>
                  ))}
                </div>
              );
            })}
          </nav>
          <div className="side__foot">
            <b>{me.name || me.email}</b>
            <span>{me.role}{me.totp ? ' · 2-step on' : ''}</span>
            <button className="btn btn--sm btn--block" style={{ marginTop: 10 }} onClick={logout}>Sign out</button>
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
            <h1>{label}</h1>
            <div className="row">
              {d?.features?.maintenance && <span className="pill pill--red"><i /> Maintenance on</span>}
              {d?.policy && <button className={`pill ${d.policy === 'all' ? 'pill--amber' : 'pill--mint'}`} onClick={() => go('sources')}><i /> Policy: {d.policy}</button>}
            </div>
          </div>
          <div className="content">
            {err && <div className="err">{err} <button className="btn btn--sm" onClick={load}>Retry</button></div>}
            {!d ? <div className="empty">Loading…</div> : (
              <>
                {page === 'overview' && <Overview />}
                {page === 'languages' && <Languages />}
                {page === 'sources' && <Sources />}
                {page === 'voices' && <Voices />}
                {page === 'review' && <Review />}
                {page === 'team' && <Team />}
                {page === 'models' && <Models />}
                {page === 'training' && <Training />}
                {page === 'routing' && <Routing />}
                {page === 'keys' && <Keys />}
                {page === 'features' && <Features />}
                {page === 'engine' && <Engine />}
                {page === 'activity' && <Activity />}
                {page === 'account' && <Account onOut={onOut} />}
                {page === 'settings' && <EngineSettings />}
                {page === 'clients' && <Clients />}
              </>
            )}
          </div>
        </div>
      </div>
    </DataCtx.Provider>
  );
}
