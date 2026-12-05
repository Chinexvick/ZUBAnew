import { useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, Field, Modal, OverrideSwitch, Pill, ReasonModal, useToast } from '../ui';
import { Ask } from './Sources';

export default function Keys() {
  const { d, reload, admin } = useData();
  const toast = useToast();
  const [edit, setEdit] = useState<any>(null);
  const [del, setDel] = useState<any>(null);
  const [ask, setAsk] = useState<Ask>(null);
  const flip = (p: any, enabled: boolean | null) => setAsk({
    title: enabled === null ? `Reset ${p.label} switch?` : `Switch ${p.label} ${enabled ? 'on' : 'off'}?`,
    text: enabled === false ? 'Nuru stops calling this provider, even if a key is set.' : 'Nuru may call this provider when routing picks it.',
    confirm: enabled === false ? 'Switch off' : 'Confirm',
    run: async (reason) => { await api('/api/admin?action=switch', { body: { kind: 'item', name: `provider:${p.id}`, enabled, reason } }); await reload(); },
  });
  return (
    <>
      <Card title="Provider API keys" sub="Keys are encrypted with AES-256-GCM on the server and can never be read back here, only replaced. The engine receives them only with a 'Switches + API keys' token.">
        <div className="list">
          {d.providers.map((p: any) => (
            <div className="li" key={p.id}>
              <div className="li__main">
                <div className="li__title">
                  {p.label}
                  {p.configured ? <Pill tone="mint">Key ···{p.last4}</Pill> : <Pill tone="off">No key</Pill>}
                  {(p.tasks || []).includes('app') && <Pill tone="mint" dot={false}>ZuaLingo app</Pill>}
                  {p.adapter && (p.tasks || []).some((t: string) => t !== 'app') && <Pill tone="deep" dot={false}>Nuru engine</Pill>}
                  {!p.adapter && <Pill dot={false}>Stored only</Pill>}
                </div>
                <div className="li__meta">{p.does} · {p.languages}</div>
                <div className="li__why">{p.note}</div>
                <div className="li__why"><span className="mono">{p.env}</span>{p.configured && ` · set ${ago(p.set_at)} by ${p.set_by}`} · <a href={p.url} target="_blank" rel="noreferrer noopener">Get a key ↗</a></div>
                {admin && (
                  <div className="row" style={{ marginTop: 8 }}>
                    <button className="btn btn--sm btn--mint" onClick={() => setEdit(p)}>{p.configured ? 'Replace key' : 'Add key'}</button>
                    {p.configured && <button className="btn btn--sm btn--danger" onClick={() => setDel(p)}>Remove</button>}
                  </div>
                )}
              </div>
              {!p.adapter ? null : admin ? <OverrideSwitch on={p.enabled} manual={p.manual} label={`Use ${p.label}`} onSet={(v) => flip(p, v)} /> : <Pill tone={p.enabled ? 'mint' : 'off'}>{p.enabled ? 'On' : 'Off'}</Pill>}
            </div>
          ))}
        </div>
      </Card>
      {edit && <KeyModal p={edit} onClose={() => setEdit(null)} />}
      {del && (
        <Modal title={`Remove the ${del.label} key?`} sub="The engine stops using it on its next config pull." onClose={() => setDel(null)}>
          <div className="row row--end">
            <button className="btn" onClick={() => setDel(null)}>Cancel</button>
            <button className="btn btn--deep" onClick={async () => { await api('/api/admin?action=key.delete', { body: { provider: del.id } }); setDel(null); await reload(); toast('Key removed'); }}>Remove</button>
          </div>
        </Modal>
      )}
      {ask && <ReasonModal {...ask} onClose={() => setAsk(null)} />}
    </>
  );
}

function KeyModal({ p, onClose }: { p: any; onClose: () => void }) {
  const { reload } = useData();
  const toast = useToast();
  const [key, setKey] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);
  return (
    <Modal title={`${p.configured ? 'Replace' : 'Add'} ${p.label} key`} sub={`Paste the key from your ${p.label} dashboard. It is encrypted before it is stored and never shown again.`} onClose={onClose}>
      <form onSubmit={async (e) => {
        e.preventDefault(); setBusy(true);
        try { await api('/api/admin?action=key.set', { body: { provider: p.id, key } }); setKey(''); await reload(); toast('Key saved and encrypted'); onClose(); } catch (x) { setErr((x as Error).message); } finally { setBusy(false); }
      }}>
        {err && <div className="err">{err}</div>}
        <Field label="API key"><input className="input mono" type="password" autoComplete="off" spellCheck={false} value={key} onChange={(e) => setKey(e.target.value)} required autoFocus /></Field>
        <div className="row row--end">
          <button type="button" className="btn" onClick={onClose}>Cancel</button>
          <button className="btn btn--deep" disabled={busy || key.trim().length < 8}>{busy ? 'Encrypting…' : 'Save key'}</button>
        </div>
      </form>
    </Modal>
  );
}
