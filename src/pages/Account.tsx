import { useEffect, useState } from 'react';
import QRCode from 'qrcode';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, CopyBox, Field, Pill, useToast } from '../ui';

export default function Account({ onOut }: { onOut: () => void }) {
  const { me, d, reload } = useData();
  const toast = useToast();
  const [cur, setCur] = useState('');
  const [next, setNext] = useState('');
  const [msg, setMsg] = useState<[string, string] | null>(null);
  const [totp, setTotp] = useState<{ secret: string; uri: string; qr: string } | null>(null);
  const [code, setCode] = useState('');
  const [on, setOn] = useState<boolean>(me.totp);
  const [sessions, setSessions] = useState<any[]>(d?.sessions || []);
  useEffect(() => { if (d?.sessions) setSessions(d.sessions); }, [d]);
  const begin = async () => {
    const r = await api('/api/auth?action=totp-begin', { body: {} });
    setTotp({ ...r, qr: await QRCode.toDataURL(r.uri, { margin: 1, width: 220, color: { dark: '#1d2b25', light: '#ffffff' } }) });
  };
  return (
    <div className="grid grid--2">
      <Card title="Two-step sign-in" sub="After your password, enter a 6-digit code from an authenticator app (Google Authenticator, Authy, 1Password). Strongly recommended for admins.">
        {on && !totp ? (
          <>
            <p><Pill tone="mint">On</Pill></p>
            <form onSubmit={async (e) => {
              e.preventDefault();
              const pw = (e.currentTarget.elements.namedItem('pw') as HTMLInputElement).value;
              try { await api('/api/auth?action=totp-disable', { body: { password: pw, code } }); setOn(false); setCode(''); toast('Two-step sign-in turned off'); } catch (x) { toast((x as Error).message, 'err'); }
            }}>
              <Field label="Password"><input name="pw" className="input" type="password" autoComplete="current-password" required /></Field>
              <Field label="Current 6-digit code"><input className="input mono" inputMode="numeric" maxLength={6} value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))} required /></Field>
              <button className="btn btn--danger">Turn off</button>
            </form>
          </>
        ) : totp ? (
          <>
            <ol className="steps-list">
              <li>Open your authenticator app and scan this code:</li>
            </ol>
            <img className="qr" src={totp.qr} alt="QR code for your authenticator app" width={220} height={220} />
            <p className="hint">Can't scan? Enter this key by hand:</p>
            <CopyBox text={totp.secret} />
            <ol className="steps-list" start={2}><li>Type the 6-digit code the app shows:</li></ol>
            <form className="row" onSubmit={async (e) => {
              e.preventDefault();
              try { await api('/api/auth?action=totp-enable', { body: { code } }); setOn(true); setTotp(null); setCode(''); toast('Two-step sign-in is on'); reload(); } catch (x) { toast((x as Error).message, 'err'); }
            }}>
              <input className="input mono" style={{ maxWidth: 160 }} inputMode="numeric" maxLength={6} value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))} required autoFocus />
              <button className="btn btn--deep">Turn on</button>
              <button type="button" className="btn" onClick={() => setTotp(null)}>Cancel</button>
            </form>
          </>
        ) : (
          <button className="btn btn--mint" onClick={begin}>Set up two-step sign-in</button>
        )}
      </Card>
      <Card title="Change password" sub="At least 14 characters with upper case, lower case and a number. Other devices are signed out.">
        {msg && <div className={msg[0]}>{msg[1]}</div>}
        <form onSubmit={async (e) => {
          e.preventDefault();
          try { await api('/api/auth?action=password', { body: { current: cur, next } }); setCur(''); setNext(''); setMsg(['ok', 'Password changed.']); } catch (x) { setMsg(['err', (x as Error).message]); }
        }}>
          <Field label="Current password"><input className="input" type="password" autoComplete="current-password" value={cur} onChange={(e) => setCur(e.target.value)} required /></Field>
          <Field label="New password"><input className="input" type="password" autoComplete="new-password" value={next} onChange={(e) => setNext(e.target.value)} required minLength={14} /></Field>
          <button className="btn btn--deep">Update password</button>
        </form>
      </Card>
      <Card title="You" sub={me.email}>
        <div className="kv"><span>Name</span><b>{me.name || '—'}</b><span>Role</span><b>{me.role}</b>{me.role === 'reviewer' && <><span>Languages</span><b>{me.languages.join(', ')}</b></>}</div>
      </Card>
      <Card title="Signed-in devices" sub="Sessions end after 12 hours, or 60 minutes without activity.">
        <div className="list">
          {sessions.length ? sessions.map((s: any, i: number) => (
            <div className="li" key={i}>
              <div className="li__main">
                <div className="li__title">{s.ua?.match(/(Android|iPhone|iPad|Windows|Mac OS X|Linux)/)?.[0] || 'Device'} {s.current && <Pill tone="mint">This device</Pill>}</div>
                <div className="li__meta">IP {s.ip} · active {ago(s.last_seen)}</div>
              </div>
            </div>
          )) : <p className="sub">This device.</p>}
        </div>
        <div className="row" style={{ marginTop: 10 }}>
          <button className="btn btn--sm" onClick={async () => { const r = await api('/api/auth?action=logout-others', { body: {} }); toast(`Signed out ${r.revoked} other device(s)`); reload(); }}>Sign out other devices</button>
          <button className="btn btn--sm btn--danger" onClick={async () => { await api('/api/auth?action=logout', { body: {} }); onOut(); }}>Sign out</button>
        </div>
      </Card>
    </div>
  );
}
