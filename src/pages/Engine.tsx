import { useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, CopyBox, Empty, Pill, Seg, useToast } from '../ui';

export default function Engine() {
  const { d, reload, admin } = useData();
  const toast = useToast();
  const [label, setLabel] = useState('Colab GPU');
  const [scope, setScope] = useState<'switches' | 'switches+keys'>('switches+keys');
  const [fresh, setFresh] = useState('');
  const origin = location.origin;
  const live = (t: any) => t.heartbeat_at && Date.now() - new Date(t.heartbeat_at).getTime() < 3 * 60000;
  return (
    <>
      <Card title="Connected engines" sub="Each engine (Colab, a GPU server) checks in every minute, pulls your switches and runs queued jobs.">
        {d.tokens.filter((t: any) => !t.revoked_at && t.heartbeat_at).length ? (
          <div className="list">
            {d.tokens.filter((t: any) => !t.revoked_at && t.heartbeat_at).map((t: any) => (
              <div className="li" key={t.id}>
                <span className={`engine-dot engine-dot--light ${live(t) ? 'on' : ''}`}><i /></span>
                <div className="li__main">
                  <div className="li__title">{t.label} {live(t) ? <Pill tone="mint">Online</Pill> : <Pill tone="off">Offline</Pill>}</div>
                  <div className="li__meta">{[t.heartbeat?.gpu, t.heartbeat?.host, t.heartbeat?.version && `v${t.heartbeat.version}`].filter(Boolean).join(' · ') || 'No details'} · last check-in {ago(t.heartbeat_at)}</div>
                  {t.heartbeat?.note && <div className="li__why">{t.heartbeat.note}</div>}
                </div>
              </div>
            ))}
          </div>
        ) : <Empty title="No engine has checked in yet">Create a token below, add it to Colab Secrets, and run the notebook's "Connect to dashboard" cell.</Empty>}
      </Card>
      <Card title="Engine tokens" sub="A token lets one engine talk to this dashboard. Create one per machine; revoke it if a machine is lost.">
        {fresh ? (
          <div className="ok">
            <b>Copy this token now. It will not be shown again.</b>
            <div style={{ marginTop: 8 }}><CopyBox text={fresh} /></div>
            <p className="sub">In Colab: 🔑 Secrets → add <span className="mono">NURU_ENGINE_TOKEN</span> with this value, and <span className="mono">NURU_ADMIN_URL</span> = <span className="mono">{origin}</span>. Never paste it in a chat or commit it.</p>
            <button className="btn btn--sm" onClick={() => setFresh('')}>Done</button>
          </div>
        ) : admin && (
          <form className="row" onSubmit={async (e) => {
            e.preventDefault();
            try { const r = await api('/api/admin?action=token.create', { body: { label, scope } }); setFresh(r.token); await reload(); } catch (x) { toast((x as Error).message, 'err'); }
          }}>
            <input className="input" style={{ flex: '1 1 180px' }} value={label} onChange={(e) => setLabel(e.target.value)} placeholder="Token name" required />
            <Seg value={scope} onChange={setScope} options={[['switches', 'Switches only'], ['switches+keys', 'Switches + API keys']]} />
            <button className="btn btn--deep">Create token</button>
          </form>
        )}
        <div className="list" style={{ marginTop: 12 }}>
          {d.tokens.map((t: any) => (
            <div className="li" key={t.id}>
              <div className="li__main">
                <div className="li__title">{t.label} {t.revoked_at ? <Pill tone="off">Revoked</Pill> : <Pill tone="mint">Active</Pill>} <Pill dot={false}>{t.scope === 'switches+keys' ? 'Switches + keys' : 'Switches only'}</Pill></div>
                <div className="li__meta"><span className="mono">{t.prefix}…</span> · created {ago(t.created_at)} by {t.created_by} · last used {ago(t.last_used)}</div>
              </div>
              {admin && !t.revoked_at && <button className="btn btn--sm btn--danger" onClick={async () => { await api('/api/admin?action=token.revoke', { body: { id: t.id } }); await reload(); toast('Token revoked'); }}>Revoke</button>}
            </div>
          ))}
        </div>
      </Card>
      <Card title="What the engine does with this dashboard" sub="Built into the Nuru engine (nuru/platform/control.py).">
        <div className="code">{`# in Colab (Secrets: NURU_ADMIN_URL, NURU_ENGINE_TOKEN)
from nuru.platform import control
control.sync()          # pulls policy, switches, routing, app switches, keys
control.run_worker()    # checks in every minute, runs queued jobs,
                        # sends progress, models, voices and review checks back

# raw API
GET  ${origin}/api/engine?action=config
POST ${origin}/api/engine?action=heartbeat | job-next | job-update
POST ${origin}/api/engine?action=review-items | model | voice
Authorization: Bearer $NURU_ENGINE_TOKEN`}</div>
      </Card>
    </>
  );
}
