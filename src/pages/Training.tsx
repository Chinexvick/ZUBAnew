import { useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, Empty, Field, Modal, Pill, Seg, Slider, useToast, Bar } from '../ui';

const KINDS: [string, string, string][] = [
  ['voice', 'Voice', 'Train a native voice from studio recordings (GPU, 1–3 h)'],
  ['restore', 'Tone restorer', 'Learn to add missing tone marks and letters'],
  ['langid', 'Language detection', 'Retrain detection across all languages'],
  ['asr', 'Speech recognition', 'Fine-tune speech-to-text for a language'],
  ['translate', 'Translation', 'Fine-tune translation for a language pair'],
  ['eval', 'Evaluation', 'Re-test a language and send new checks to native review'],
  ['data', 'Data build', 'Download and clean data for a language'],
];
// settings each job kind accepts (same list as the engine worker)
const PARAMS: Record<string, string[]> = { voice: ['epochs', 'speaker'], restore: ['epochs'], langid: ['epochs'], translate: ['epochs'], asr: ['limit'], eval: ['review_samples'], data: [] };
const TONE: Record<string, 'mint' | 'amber' | 'red' | 'off' | 'deep'> = { queued: 'deep', running: 'amber', done: 'mint', failed: 'red', cancelled: 'off' };

export default function Training() {
  const { d, reload, admin, go } = useData();
  const toast = useToast();
  const [show, setShow] = useState(false);
  const [f, setF] = useState('active');
  const [log, setLog] = useState<number | null>(null);
  const online = d.tokens.some((t: any) => !t.revoked_at && t.heartbeat_at && Date.now() - new Date(t.heartbeat_at).getTime() < 3 * 60000);
  const list = d.jobs.filter((j: any) => f === 'all' || (f === 'active' ? ['queued', 'running'].includes(j.status) : j.status === f));
  const names = Object.fromEntries(d.languages.map((l: any) => [l.code, l.name]));
  const act = async (action: string, id: number, msg: string) => {
    try { await api(`/api/admin?action=${action}`, { body: { id } }); await reload(); toast(msg); } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <>
      <div className="hero hero--sm">
        <div className="spread wrap-sm">
          <div>
            <h2>Training jobs</h2>
            <p>Queue work here; the engine on the GPU (Colab) picks jobs up in priority order, reports progress, and sends results and review checks back.</p>
          </div>
          <div className="row">
            <span className={`engine-dot ${online ? 'on' : ''}`}><i /> Engine {online ? 'online' : 'offline'}</span>
            {admin && <button className="btn btn--mint" onClick={() => setShow(true)}>New job</button>}
          </div>
        </div>
      </div>
      {!online && <div className="note">No engine is connected right now, so jobs wait in the queue. <button className="link" onClick={() => go('engine')}>Connect the engine</button></div>}
      <Seg value={f} onChange={setF} options={[['active', 'Active'], ['done', 'Done'], ['failed', 'Failed'], ['cancelled', 'Cancelled'], ['all', 'All']]} />
      <Card>
        {list.length ? (
          <div className="list">
            {list.map((j: any) => (
              <div className="li li--col" key={j.id}>
                <div className="spread">
                  <div className="li__main">
                    <div className="li__title">{j.title} <Pill tone={TONE[j.status]}>{j.status}</Pill></div>
                    <div className="li__meta">#{j.id} · {KINDS.find((k) => k[0] === j.kind)?.[1]}{j.language ? ` · ${names[j.language] || j.language}` : ''} · priority {j.priority} · by {j.created_by} {ago(j.created_at)}{j.worker ? ` · on ${j.worker}` : ''}</div>
                  </div>
                  {admin && (
                    <div className="row">
                      {['queued', 'running'].includes(j.status) && <button className="btn btn--sm btn--danger" onClick={() => act('job.cancel', j.id, 'Cancelled')}>Cancel</button>}
                      {['failed', 'cancelled'].includes(j.status) && <button className="btn btn--sm" onClick={() => act('job.retry', j.id, 'Back in the queue')}>Retry</button>}
                    </div>
                  )}
                </div>
                {j.status === 'running' && <div className="row"><Bar v={j.progress} /><span className="muted">{Math.round(j.progress * 100)}%</span></div>}
                {Object.keys(j.metrics || {}).length > 0 && <div className="li__why mono">{JSON.stringify(j.metrics)}</div>}
                {j.log && <button className="link" onClick={() => setLog(log === j.id ? null : j.id)}>{log === j.id ? 'Hide log' : 'Show log'}</button>}
                {log === j.id && <pre className="code code--log">{j.log}</pre>}
              </div>
            ))}
          </div>
        ) : <Empty title="No jobs here">{admin ? 'Tap “New job” to queue training.' : ''}</Empty>}
      </Card>
      {show && <NewJob onClose={() => setShow(false)} />}
    </>
  );
}

function NewJob({ onClose }: { onClose: () => void }) {
  const { d, reload } = useData();
  const toast = useToast();
  const [kind, setKind] = useState('voice');
  const [lang, setLang] = useState('twi');
  const [prio, setPrio] = useState(5);
  const [epochs, setEpochs] = useState<number>(d.engine?.training?.epochs ?? 8);
  const [limit, setLimit] = useState(300);
  const [samples, setSamples] = useState(30);
  const [speaker, setSpeaker] = useState('');
  const [err, setErr] = useState('');
  const langs = (d.languages as any[]).filter((l) => kind === 'voice' || kind === 'asr' ? l.tier && l.tier !== 'text' : kind === 'restore' || kind === 'translate' ? l.core : true)
    .sort((a, b) => a.name.localeCompare(b.name));
  const name = d.languages.find((l: any) => l.code === lang)?.name || lang;
  const title = `${KINDS.find((k) => k[0] === kind)?.[1]} · ${kind === 'langid' ? 'all languages' : name}`;
  return (
    <Modal title="New training job" sub="The engine picks it up on its next check." onClose={onClose} wide>
      {err && <div className="err">{err}</div>}
      <Field label="What to train">
        <div className="kinds">
          {KINDS.map(([k, t, s]) => (
            <button type="button" key={k} className={`kind ${kind === k ? 'on' : ''}`} onClick={() => setKind(k)}><b>{t}</b><span>{s}</span></button>
          ))}
        </div>
      </Field>
      {kind !== 'langid' && (
        <Field label="Language"><select className="input" value={lang} onChange={(e) => setLang(e.target.value)}>{langs.map((l) => <option key={l.code} value={l.code}>{l.name} ({l.code}){l.tier ? ` · tier ${l.tier}` : ''}</option>)}</select></Field>
      )}
      {kind === 'voice' && <Field label="Speaker (optional)" hint="Leave empty to let the engine pick the best-recorded native speaker."><input className="input" value={speaker} onChange={(e) => setSpeaker(e.target.value)} placeholder="e.g. waxal_twi_2" /></Field>}
      {PARAMS[kind].includes('epochs') && <Field label="Training rounds (epochs)" hint={kind === 'voice' ? 'Default comes from Engine settings → Voice training.' : undefined}><Slider value={epochs} min={1} max={kind === 'translate' ? 20 : 60} step={1} onChange={setEpochs} /></Field>}
      {PARAMS[kind].includes('limit') && <Field label="Clips to test"><Slider value={limit} min={10} max={2000} step={10} onChange={setLimit} /></Field>}
      {PARAMS[kind].includes('review_samples') && <Field label="Checks to send to native review"><Slider value={samples} min={1} max={100} step={1} onChange={setSamples} /></Field>}
      <Field label="Priority" hint="1 runs first."><Slider value={prio} min={1} max={9} step={1} onChange={setPrio} /></Field>
      <div className="row row--end">
        <button className="btn" onClick={onClose}>Cancel</button>
        <button className="btn btn--deep" onClick={async () => {
          try {
            const params: Record<string, unknown> = {};
            if (PARAMS[kind].includes('epochs')) params.epochs = epochs;
            if (PARAMS[kind].includes('limit')) params.limit = limit;
            if (PARAMS[kind].includes('review_samples')) params.review_samples = samples;
            if (kind === 'voice' && speaker) params.speaker = speaker;
            await api('/api/admin?action=job.create', { body: { kind, language: kind === 'langid' ? null : lang, title, priority: prio, params } });
            await reload(); toast('Job queued'); onClose();
          } catch (x) { setErr((x as Error).message); }
        }}>Queue “{title}”</button>
      </div>
    </Modal>
  );
}
