import { useData, Page } from '../App';
import { ago } from '../api';
import { Card, Icon, Pill, Stat, Bar } from '../ui';

export default function Overview() {
  const { d, go } = useData();
  const langs = d.languages as any[];
  const speech = langs.filter((l) => l.tier && l.tier !== 'text');
  const live = d.lang_settings.filter((l: any) => l.live).length;
  const voicesLive = d.voices.filter((v: any) => v.status === 'live').length;
  const voicesTrained = d.voices.filter((v: any) => ['trained', 'in_review', 'live'].includes(v.status)).length;
  const modelsLive = d.models.filter((m: any) => m.status === 'live').length;
  const reviewedModels = d.models.filter((m: any) => m.gates[1].passed).length;
  const open = d.review.reduce((n: number, r: any) => n + Number(r.open), 0);
  const answers = d.review.reduce((n: number, r: any) => n + Number(r.answers), 0);
  const reviewers = d.team.filter((u: any) => u.role === 'reviewer' && u.active).length;
  const admins = d.team.filter((u: any) => u.role === 'admin' && u.active && !u.pending).length;
  const keys = d.providers.filter((p: any) => p.configured).length;
  const running = d.jobs.filter((j: any) => j.status === 'running');
  const queued = d.jobs.filter((j: any) => j.status === 'queued');
  const hb = d.tokens.filter((t: any) => !t.revoked_at && t.heartbeat_at).sort((a: any, b: any) => +new Date(b.heartbeat_at) - +new Date(a.heartbeat_at))[0];
  const online = hb && Date.now() - new Date(hb.heartbeat_at).getTime() < 3 * 60000;

  const alerts: [string, string, Page, 'red' | 'amber'][] = [];
  if (d.features.maintenance) alerts.push(['Maintenance mode is on', 'The Zualingo app shows a maintenance message.', 'features', 'red']);
  if (d.policy === 'all') alerts.push(['Policy is "Everything"', 'Non-commercial and unlicensed data is being used.', 'sources', 'amber']);
  if (!online) alerts.push(['Engine is offline', hb ? `Last seen ${ago(hb.heartbeat_at)}.` : 'No engine has connected yet. Create a token and add it to Colab.', 'engine', 'amber']);
  if (!keys) alerts.push(['No provider API keys', 'Fallback voices, speech recognition and translation are unavailable.', 'keys', 'amber']);
  if (!reviewers) alerts.push(['No native reviewers yet', 'Models cannot pass gate 2 (native review) without them.', 'team', 'amber']);
  if (admins < 2) alerts.push(['Only one admin', 'Releases need 2 different admins to approve. Invite a second admin.', 'team', 'amber']);

  const funnel: [string, number, Page][] = [
    ['Speech data found', speech.length, 'languages'],
    ['Text engine', langs.filter((l) => l.core).length, 'languages'],
    ['Tone restoration', langs.filter((l) => l.restorer).length, 'models'],
    ['Voices trained', voicesTrained, 'voices'],
    ['Passed native review', reviewedModels, 'models'],
    ['Live in app', live, 'languages'],
  ];
  const max = funnel[0][1] || 1;

  return (
    <>
      <div className="hero">
        <div className="spread wrap-sm">
          <div>
            <h2>Nuru engine control</h2>
            <p>Policy <b>{d.policy}</b> · {d.sources.filter((s: any) => s.enabled).length}/{d.sources.length} data sources on · {modelsLive} live models · {voicesLive} live voices</p>
          </div>
          <div className={`engine-dot ${online ? 'on' : ''}`}><i /> Engine {online ? 'online' : 'offline'}{hb?.heartbeat?.gpu ? ` · ${hb.heartbeat.gpu}` : ''}</div>
        </div>
        <div className="row" style={{ marginTop: 18 }}>
          <button className="btn btn--mint" onClick={() => go('review')}>Open native review</button>
          <button className="btn btn--ghost-light" onClick={() => go('training')}>Training jobs</button>
          <button className="btn btn--ghost-light" onClick={() => go('features')}>App switches</button>
        </div>
      </div>

      {alerts.length > 0 && (
        <Card title="Needs attention" sub="Tap one to fix it.">
          <div className="list">
            {alerts.map(([t, m, p, tone]) => (
              <button className="li li--btn" key={t} onClick={() => go(p)}>
                <span className={`alert-ic alert-ic--${tone}`}><Icon n="alert" /></span>
                <div className="li__main"><div className="li__title">{t}</div><div className="li__meta">{m}</div></div>
                <span className="li__go">›</span>
              </button>
            ))}
          </div>
        </Card>
      )}

      <div className="grid grid--stats">
        <Stat label="Languages with speech" value={speech.length} sub={`${live} live in the app`} />
        <Stat label="Waiting for review" value={open} sub={`${answers} answers · ${reviewers} reviewers`} tone={open ? 'amber' : undefined} />
        <Stat label="Training" value={running.length} sub={`${queued.length} queued`} />
        <Stat label="Provider keys" value={`${keys}/${d.providers.length}`} sub={`${d.tokens.filter((t: any) => !t.revoked_at).length} engine tokens`} />
      </div>

      <div className="grid grid--2">
        <Card title="Pipeline" sub="From data to a voice people hear in the app.">
          <div className="funnel">
            {funnel.map(([l, n, p]) => (
              <button key={l} className="funnel__row" onClick={() => go(p)}>
                <span>{l}</span>
                <div className="funnel__bar"><i style={{ width: `${Math.max(2, (n / max) * 100)}%` }} /></div>
                <b>{n}</b>
              </button>
            ))}
          </div>
        </Card>
        <Card title="Models" sub="Release progress through the 5 gates." action={<button className="btn btn--sm" onClick={() => go('models')}>Open</button>}>
          <div className="list">
            {d.models.slice(0, 6).map((m: any) => {
              const n = m.gates.filter((g: any) => g.passed).length;
              return (
                <div className="li" key={m.name}>
                  <div className="li__main"><div className="li__title">{m.name} {m.status === 'live' && <Pill tone="mint">Live</Pill>}</div><div className="li__meta">{n}/5 gates passed</div></div>
                  <Bar v={n / 5} tone={n < 3 ? 'amber' : undefined} />
                </div>
              );
            })}
          </div>
        </Card>
      </div>

      <div className="grid grid--2">
        <Card title="Training now" action={<button className="btn btn--sm" onClick={() => go('training')}>All jobs</button>}>
          {running.length + queued.length === 0 ? <p className="sub">Nothing running. Queue a voice or model from Training jobs.</p> : (
            <div className="list">
              {[...running, ...queued].slice(0, 5).map((j: any) => (
                <div className="li" key={j.id}>
                  <div className="li__main"><div className="li__title">{j.title}</div><div className="li__meta">{j.status} · {j.kind}{j.language ? ` · ${j.language}` : ''}</div></div>
                  <Bar v={j.progress} />
                </div>
              ))}
            </div>
          )}
        </Card>
        <Card title="Recent activity" action={<button className="btn btn--sm" onClick={() => go('activity')}>View all</button>}>
          <div className="list">
            {d.recent.map((r: any) => (
              <div className="li" key={r.id}>
                <div className="li__main"><div className="li__title">{r.action}</div><div className="li__meta">{r.actor}{r.target ? ` · ${r.target}` : ''}</div></div>
                <span className="li__meta">{ago(r.at)}</span>
              </div>
            ))}
          </div>
        </Card>
      </div>
    </>
  );
}
