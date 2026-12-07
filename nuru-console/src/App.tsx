import React, { useCallback, useEffect, useRef, useState } from 'react';
import { api } from './api';
import { Err, I, Spin, ToastHost, useToast } from './ui';
import { Orb } from './NuruOrb';
import { Overview, Studio, Transcribe, Translate, Clone, History, Keys, Monitoring, Help, Billing } from './pages/all';

export type User = { id: string; email: string; name: string | null; category: string | null; company: string | null; use_case: string | null; languages: string[]; onboarded: boolean };

const CATS: [string, string, string][] = [
  ['creator', 'Creator', 'Videos, podcasts, music'], ['founder', 'Founder', 'Building a company'], ['developer', 'Developer', 'Building with APIs'],
  ['educator', 'Educator', 'Teaching and training'], ['student', 'Student', 'Learning and projects'], ['business', 'Business', 'Customers and support'],
  ['healthcare', 'Healthcare', 'Patients and clinics'], ['ngo', 'NGO / Nonprofit', 'Community programs'], ['researcher', 'Researcher', 'Language and speech'],
  ['government', 'Government', 'Public services'], ['other', 'Something else', 'Tell us below'],
];

function Brand() { return <div className="brand"><img className="orb-mark" src="/nuru-mark.svg" alt="" width="34" height="34" /><span>Nuru <small>Console</small></span></div>; }

function SignIn({ onDone }: { onDone: (u: User, isNew: boolean) => void }) {
  const [step, setStep] = useState<'email' | 'code'>('email');
  const [email, setEmail] = useState(''); const [digits, setDigits] = useState(['', '', '', '', '', '']);
  const [busy, setBusy] = useState(false); const [err, setErr] = useState(''); const [wait, setWait] = useState(0);
  const refs = useRef<(HTMLInputElement | null)[]>([]);
  useEffect(() => { if (wait <= 0) return; const t = setTimeout(() => setWait(wait - 1), 1000); return () => clearTimeout(t); }, [wait]);

  async function request(e?: React.FormEvent) {
    e?.preventDefault(); setBusy(true); setErr('');
    try { await api('auth?action=request', { email }); setStep('code'); setWait(45); setTimeout(() => refs.current[0]?.focus(), 50); }
    catch (x: any) { setErr(x.message); } finally { setBusy(false); }
  }
  async function verify(code: string) {
    setBusy(true); setErr('');
    try { const r = await api('auth?action=verify', { email, code }); onDone(r.user, r.isNew); }
    catch (x: any) { setErr(x.message); setDigits(['', '', '', '', '', '']); refs.current[0]?.focus(); } finally { setBusy(false); }
  }
  function setDigit(i: number, v: string) {
    const clean = v.replace(/\D/g, '');
    if (clean.length > 1) { const d = clean.slice(0, 6).split(''); const n = [...'      '].map((_, k) => d[k] ?? ''); setDigits(n); if (d.length === 6) void verify(d.join('')); else refs.current[d.length]?.focus(); return; }
    const n = [...digits]; n[i] = clean; setDigits(n);
    if (clean && i < 5) refs.current[i + 1]?.focus();
    if (n.every(Boolean)) void verify(n.join(''));
  }
  return (
    <div className="auth">
      <div className="auth-l">
        <Brand />
        <div><h1>Voice AI for African languages.</h1><p>Text to speech, transcription, speech translation and voice cloning across 14 languages.</p></div>
        <span className="sub" style={{ color: '#a9a6e8' }}>Early access</span>
        <Orb className="orb-c auth-orb" />
      </div>
      <div className="auth-r"><div className="auth-box"><div className="m-brand"><Brand /></div>
        {step === 'email' ? (
          <form onSubmit={request}>
            <h2>Sign in or create an account</h2><p>Enter your email. We will send a 6-digit code.</p>
            <Err msg={err} />
            <div className="field"><label htmlFor="em">Email address</label><input id="em" className="in" type="email" autoComplete="email" autoFocus required placeholder="you@example.com" value={email} onChange={(e) => setEmail(e.target.value)} /></div>
            <button className="btn" style={{ width: '100%', justifyContent: 'center' }} disabled={busy || !email}>{busy ? <Spin /> : 'Send my code'}</button>
            <p className="sub" style={{ marginTop: 18 }}>By continuing you agree to use Nuru responsibly. Only clone voices you have permission to use.</p>
          </form>
        ) : (
          <div>
            <h2>Check your email</h2><p>We sent a 6-digit code to <b>{email}</b>. It expires in 10 minutes.</p>
            <Err msg={err} />
            <div className="otp" onPaste={(e) => { e.preventDefault(); setDigit(0, e.clipboardData.getData('text')); }}>
              {digits.map((d, i) => <input key={i} ref={(el) => (refs.current[i] = el)} inputMode="numeric" autoComplete={i === 0 ? 'one-time-code' : 'off'} maxLength={1} aria-label={`Digit ${i + 1}`} value={d} disabled={busy}
                onChange={(e) => setDigit(i, e.target.value)} onKeyDown={(e) => { if (e.key === 'Backspace' && !d && i > 0) refs.current[i - 1]?.focus(); }} />)}
            </div>
            {busy && <div className="tl sub"><Spin dark /> Checking…</div>}
            <div className="row" style={{ marginTop: 14 }}>
              <button className="btn ghost sm" disabled={wait > 0 || busy} onClick={() => request()}>{wait > 0 ? `Resend in ${wait}s` : 'Resend code'}</button>
              <button className="btn line sm" onClick={() => { setStep('email'); setErr(''); }}>Use another email</button>
            </div>
          </div>
        )}
      </div></div>
    </div>
  );
}

function Onboarding({ user, onDone }: { user: User; onDone: (u: User) => void }) {
  const [step, setStep] = useState(0); const [name, setName] = useState(user.name ?? ''); const [cat, setCat] = useState(user.category ?? '');
  const [company, setCompany] = useState(''); const [useCase, setUseCase] = useState(''); const [langs, setLangs] = useState<string[]>([]);
  const [all, setAll] = useState<any[]>([]); const [busy, setBusy] = useState(false); const [err, setErr] = useState('');
  useEffect(() => { api('tools?action=catalog').then((c) => setAll(c.languages)).catch(() => undefined); }, []);
  async function finish() {
    setBusy(true); setErr('');
    try { const r = await api('auth?action=profile', { name, category: cat, company, use_case: useCase, languages: langs }); onDone(r.user); }
    catch (x: any) { setErr(x.message); } finally { setBusy(false); }
  }
  return (
    <div className="onb">
      <Brand />
      <div className="steps">{[0, 1, 2].map((i) => <i key={i} className={i <= step ? 'on' : ''} />)}</div>
      <Err msg={err} />
      {step === 0 && <><h1 style={{ fontSize: 30 }}>What should we call you?</h1><p className="sub" style={{ margin: '8px 0 22px' }}>This helps us greet you properly.</p>
        <div className="field"><label htmlFor="nm">Your name</label><input id="nm" className="in" autoFocus value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g. Adaeze Okafor" maxLength={80} /></div>
        <button className="btn" disabled={name.trim().length < 2} onClick={() => setStep(1)}>Continue</button></>}
      {step === 1 && <><h1 style={{ fontSize: 30 }}>Which describes you best?</h1><p className="sub" style={{ margin: '8px 0 22px' }}>We shape your workspace around what you do.</p>
        <div className="cat">{CATS.map(([id, t, d]) => <button key={id} className={cat === id ? 'on' : ''} onClick={() => setCat(id)}><b>{t}</b><span>{d}</span></button>)}</div>
        <div className="row" style={{ marginTop: 22 }}><button className="btn line" onClick={() => setStep(0)}>Back</button><button className="btn" disabled={!cat} onClick={() => setStep(2)}>Continue</button></div></>}
      {step === 2 && <><h1 style={{ fontSize: 30 }}>What will you use Nuru for?</h1><p className="sub" style={{ margin: '8px 0 22px' }}>Pick the languages you care about. You can change this later.</p>
        <div className="chips" style={{ marginBottom: 20 }}>{all.map((l) => <button key={l.code} className={'chip' + (langs.includes(l.code) ? ' on' : '')} onClick={() => setLangs(langs.includes(l.code) ? langs.filter((c) => c !== l.code) : [...langs, l.code])}>{l.name}</button>)}</div>
        <div className="field"><label htmlFor="co">Company or project (optional)</label><input id="co" className="in" value={company} onChange={(e) => setCompany(e.target.value)} maxLength={80} /></div>
        <div className="field"><label htmlFor="uc">What do you want to build? (optional)</label><textarea id="uc" className="in" style={{ minHeight: 90 }} value={useCase} onChange={(e) => setUseCase(e.target.value)} maxLength={300} /></div>
        <div className="row"><button className="btn line" onClick={() => setStep(1)}>Back</button><button className="btn" disabled={busy} onClick={finish}>{busy ? <Spin /> : 'Open my workspace'}</button></div></>}
    </div>
  );
}

const NAV: [string, string, keyof typeof I][] = [
  ['overview', 'Overview', 'home'], ['studio', 'Voice Studio', 'mic'], ['transcribe', 'Transcribe', 'text'], ['translate', 'Translate', 'swap'], ['clone', 'Clone a voice', 'user'],
  ['history', 'History', 'clock'], ['keys', 'API keys', 'key'], ['monitoring', 'Monitoring', 'chart'], ['billing', 'Billing', 'card'], ['help', 'Help and feedback', 'help'],
];

function Shell({ user, setUser, firstTime, onSignOut }: { user: User; setUser: (u: User) => void; firstTime: boolean; onSignOut: () => void }) {
  const [page, setPage] = useState(() => location.hash.slice(1) || 'overview');
  const [menu, setMenu] = useState(false); const [nav, setNav] = useState(false); const [welcome, setWelcome] = useState(false);
  const go = useCallback((p: string) => { setPage(p); setNav(false); location.hash = p; window.scrollTo(0, 0); }, []);
  useEffect(() => { if (!firstTime) return; const t = setTimeout(() => setWelcome(true), 1000); return () => clearTimeout(t); }, [firstTime]);
  const initials = (user.name || user.email).split(/[\s@]/).filter(Boolean).slice(0, 2).map((s) => s[0]!.toUpperCase()).join('');
  const title = NAV.find((n) => n[0] === page)?.[1] ?? 'Overview';
  const Page = { overview: Overview, studio: Studio, transcribe: Transcribe, translate: Translate, clone: Clone, history: History, keys: Keys, monitoring: Monitoring, billing: Billing, help: Help }[page] ?? Overview;
  return (
    <div className="shell">
      {nav && <div className="scrim" onClick={() => setNav(false)} />}
      <aside className={'side' + (nav ? ' open' : '')}><Brand />
        <div className="nav-h">WORKSPACE</div>
        {NAV.slice(0, 5).map(([id, t, ic]) => <button key={id} className={'nav' + (page === id ? ' on' : '')} onClick={() => go(id)}>{I[ic]}{t}</button>)}
        <div className="nav-h">DEVELOPERS</div>
        {NAV.slice(5, 8).map(([id, t, ic]) => <button key={id} className={'nav' + (page === id ? ' on' : '')} onClick={() => go(id)}>{I[ic]}{t}</button>)}
        <div className="nav-h">ACCOUNT</div>
        {NAV.slice(8).map(([id, t, ic]) => <button key={id} className={'nav' + (page === id ? ' on' : '')} onClick={() => go(id)}>{I[ic]}{t}</button>)}
        <div className="side-foot">Nuru by Zualingo · early access</div>
      </aside>
      <div className="main">
        <div className="top"><button className="burger" aria-label="Menu" onClick={() => setNav(true)}><svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round"><path d="M4 7h16M4 12h16M4 17h16"/></svg></button><h2>{title}</h2><span className="pill early">Early access</span><span className="grow" />
          <span className="pill"><i />All systems normal</span>
          <div className="me"><button className="avatar" aria-label="Account" onClick={() => setMenu(!menu)}>{initials}</button>
            {menu && <div className="menu" onMouseLeave={() => setMenu(false)}><div><b>{user.name}</b></div><div className="em">{user.email}</div>
              <button onClick={async () => { await api('auth?action=revoke_others', {}); setMenu(false); }}>Sign out other devices</button>
              <button onClick={onSignOut}>Sign out</button></div>}</div></div>
        <div className="page"><Page user={user} go={go} setUser={setUser} /></div>
      </div>
      {welcome && <div className="welcome" onClick={() => setWelcome(false)}><div className="box" onClick={(e) => e.stopPropagation()}><Orb className="orb-c" speaking />
        <h2>Welcome{user.name ? ', ' + user.name.split(' ')[0] : ''}</h2><p>Your account is ready. We sent a confirmation to {user.email}. Start with Voice Studio.</p>
        <button className="btn" onClick={() => { setWelcome(false); go('studio'); }}>Open Voice Studio</button></div></div>}
    </div>
  );
}

export default function App() {
  const [user, setUser] = useState<User | null | undefined>(undefined); const [first, setFirst] = useState(false);
  useEffect(() => { api('auth?action=me').then((r) => setUser(r.user)).catch(() => setUser(null)); }, []);
  if (user === undefined) return <div style={{ display: 'grid', placeItems: 'center', height: '100%' }}><Spin dark /></div>;
  return <ToastHost>{!user ? <SignIn onDone={(u, n) => { setUser(u); setFirst(n); }} />
    : !user.onboarded ? <Onboarding user={user} onDone={(u) => { setUser(u); setFirst(true); }} />
    : <Shell user={user} setUser={setUser} firstTime={first} onSignOut={async () => { await api('auth?action=logout', {}); setUser(null); setFirst(false); }} />}</ToastHost>;
}
void useToast;
