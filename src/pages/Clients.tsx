import { useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, CopyBox, Empty, Field, Modal, Pill, Seg, useToast } from '../ui';

const SCOPE: Record<string, [string, string, 'mint' | 'deep' | 'amber']> = {
  internal: ['Internal', 'Your team and backend. Can use languages that are not live yet and works during maintenance.', 'deep'],
  app: ['Zualingo app', 'The learning app. Live languages only.', 'mint'],
  public: ['Developer', 'Outside developers. Refused while “Nuru API open to developers” is off.', 'amber'],
};

export default function Clients() {
  const { d, reload, admin, go } = useData();
  const toast = useToast();
  const [open, setOpen] = useState(false);
  const [fresh, setFresh] = useState('');
  return (
    <>
      <div className="hero hero--sm">
        <div className="spread wrap-sm">
          <div>
            <h2>API clients</h2>
            <p>Who may call the Nuru engine's API (speak, restore, detect, normalise). Keys are shown once; the engine only ever sees a fingerprint of each key.</p>
          </div>
          {admin && <button className="btn btn--mint" onClick={() => setOpen(true)}>New API key</button>}
        </div>
      </div>
      {!d.features.api_public && <div className="note">The public developer API is <b>off</b>, so “Developer” keys are refused. <button className="link" onClick={() => go('features')}>Change in App & API switches</button></div>}
      {fresh && (
        <Card title="Copy this key now" sub="It will not be shown again. Store it in the app's server settings, never in the app itself.">
          <CopyBox text={fresh} />
          <button className="btn btn--sm" style={{ marginTop: 10 }} onClick={() => setFresh('')}>Done</button>
        </Card>
      )}
      <Card title="Keys">
        {d.clients.length ? (
          <div className="list">
            {d.clients.map((c: any) => (
              <div className="li" key={c.id}>
                <div className="li__main">
                  <div className="li__title">{c.label} <Pill tone={SCOPE[c.scope][2]} dot={false}>{SCOPE[c.scope][0]}</Pill>{c.revoked_at && <Pill tone="off">Revoked</Pill>}</div>
                  <div className="li__meta"><span className="mono">{c.prefix}…</span> · {c.rate_limit ? `${c.rate_limit} requests/min` : `default limit (${d.features.rate_limit_per_min}/min)`} · created {ago(c.created_at)} by {c.created_by}</div>
                </div>
                {admin && !c.revoked_at && <button className="btn btn--sm btn--danger" onClick={async () => { await api('/api/admin?action=client.revoke', { body: { id: c.id } }); await reload(); toast('Key revoked. The engine stops accepting it within a minute.'); }}>Revoke</button>}
              </div>
            ))}
          </div>
        ) : <Empty title="No API keys yet">Create one for the Zualingo app's server.</Empty>}
      </Card>
      {open && <NewClient onClose={() => setOpen(false)} onKey={setFresh} />}
    </>
  );
}

function NewClient({ onClose, onKey }: { onClose: () => void; onKey: (k: string) => void }) {
  const { reload } = useData();
  const [label, setLabel] = useState('Zualingo app');
  const [scope, setScope] = useState<'internal' | 'app' | 'public'>('app');
  const [rl, setRl] = useState('');
  const [err, setErr] = useState('');
  return (
    <Modal title="New API key" onClose={onClose}>
      {err && <div className="err">{err}</div>}
      <Field label="Name"><input className="input" value={label} onChange={(e) => setLabel(e.target.value)} /></Field>
      <Field label="Who is it for?" hint={SCOPE[scope][1]}><Seg value={scope} onChange={setScope} options={[['app', 'Zualingo app'], ['internal', 'Internal'], ['public', 'Developer']]} /></Field>
      <Field label="Requests per minute (optional)" hint="Leave empty to use the default from App & API switches."><input className="input" inputMode="numeric" value={rl} onChange={(e) => setRl(e.target.value.replace(/\D/g, ''))} /></Field>
      <div className="row row--end">
        <button className="btn" onClick={onClose}>Cancel</button>
        <button className="btn btn--deep" onClick={async () => {
          try { const r = await api('/api/admin?action=client.create', { body: { label, scope, rate_limit: rl ? Number(rl) : null } }); await reload(); onKey(r.key); onClose(); } catch (x) { setErr((x as Error).message); }
        }}>Create key</button>
      </div>
    </Modal>
  );
}
