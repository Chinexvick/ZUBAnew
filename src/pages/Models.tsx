import { useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, Field, Modal, Pill, ReasonModal, Seg, useToast, pct, Bar } from '../ui';
import { Ask } from './Sources';

const TASK: Record<string, string> = { detect: 'Language detection', restore: 'Tone & letter restoration', tts: 'Voice', asr: 'Speech recognition', translate: 'Translation' };
const STATUS_TONE: Record<string, 'mint' | 'amber' | 'off' | 'red' | 'deep'> = { live: 'mint', candidate: 'amber', approved: 'deep', retired: 'off', rejected: 'red' };

export default function Models() {
  const { d, arg, admin, me } = useData();
  const [f, setF] = useState('all');
  const names = Object.fromEntries(d.languages.map((l: any) => [l.code, l.name]));
  const list = d.models.filter((m: any) => f === 'all' || m.status === f || (f === 'ready' && m.all_passed && m.status !== 'live'));
  const sorted = arg ? [...list].sort((a: any, b: any) => Number(b.name === arg) - Number(a.name === arg)) : list;
  return (
    <>
      <Card title="How a model goes live" sub="Every model must pass all five gates. Gates 1–3 are measured automatically; 4 and 5 are decided by people.">
        <div className="gatekey">
          {[['1', 'Data', 'All its training data is allowed'], ['2', 'Native review', `${d.features.min_reviewers}+ native reviewers, ${pct(d.features.review_pass_rate, 0)} correct`], ['3', 'Evaluation', 'Test score clears the bar'], ['4', 'Safety', 'An admin confirms safety checks'], ['5', 'Release', '2 different admins approve']].map(([n, t, s]) => (
            <div key={n}><em>{n}</em><b>{t}</b><span>{s}</span></div>
          ))}
        </div>
      </Card>
      <Seg value={f} onChange={setF} options={[['all', 'All'], ['live', 'Live'], ['candidate', 'Candidates'], ['ready', 'Ready to release'], ['retired', 'Retired'], ['rejected', 'Rejected']]} />
      {sorted.map((m: any) => <ModelCard key={m.name} m={m} lang={names[m.language] || m.language} admin={admin} myEmail={me.email} highlight={m.name === arg} />)}
    </>
  );
}

function ModelCard({ m, lang, admin, myEmail, highlight }: { m: any; lang: string; admin: boolean; myEmail: string; highlight: boolean }) {
  const { reload, go } = useData();
  const toast = useToast();
  const [ask, setAsk] = useState<Ask>(null);
  const [safety, setSafety] = useState(false);
  const passed = m.gates.filter((g: any) => g.passed).length;
  const iApproved = m.approvals.some((a: any) => a.email === myEmail);
  const act = async (action: string, body: Record<string, unknown>, msg: string) => {
    try { await api(`/api/admin?action=${action}`, { body: { model: m.name, ...body } }); await reload(); toast(msg); } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <section className={`card mcard ${highlight ? 'mcard--hl' : ''}`}>
      <div className="spread wrap-sm">
        <div>
          <div className="li__title" style={{ fontSize: 15 }}>{TASK[m.task] || m.task} · {lang} <Pill tone={STATUS_TONE[m.status]}>{m.status}</Pill></div>
          <div className="li__meta mono">{m.name} · {m.version} · from {m.proposed_by} · {ago(m.created_at)}</div>
        </div>
        <div className="mscore"><Bar v={m.value ?? 0} tone={m.gates[2].passed ? undefined : 'amber'} /><b>{pct(m.value)}</b><span>{m.metric}</span></div>
      </div>
      <ol className="gates">
        {m.gates.map((g: any) => (
          <li key={g.gate} className={g.passed ? 'ok' : ''}>
            <em>{g.passed ? '✓' : g.gate}</em>
            <div><b>{g.name}</b><span>{g.detail}</span></div>
          </li>
        ))}
      </ol>
      <div className="spread wrap-sm">
        <span className="muted">{passed}/5 gates passed{m.status === 'candidate' && ' · used inside the engine for testing; not public yet'}</span>
        {admin && (
          <div className="row">
            {!m.gates[1].passed && <button className="btn btn--sm" onClick={() => go('review', m.language)}>Get native review</button>}
            {m.status !== 'live' && m.status !== 'rejected' && <button className="btn btn--sm" onClick={() => setSafety(true)}>{m.gates[3].passed ? 'Redo safety check' : 'Confirm safety'}</button>}
            {m.status !== 'live' && m.status !== 'rejected' && !iApproved && <button className="btn btn--sm" onClick={() => act('approve', {}, 'Approved')}>Approve</button>}
            {m.status !== 'live' && <button className="btn btn--sm btn--mint" disabled={!m.all_passed} title={m.all_passed ? '' : 'All 5 gates must pass first'} onClick={() => act('promote', {}, `${m.name} is live`)}>Release</button>}
            {m.status === 'live' && <button className="btn btn--sm btn--danger" onClick={() => setAsk({ title: `Roll back ${m.name}?`, text: 'It stops serving at once. The previous live model (if any) comes back.', confirm: 'Roll back', run: async (reason) => { await api('/api/admin?action=rollback', { body: { model: m.name, reason } }); await reload(); } })}>Roll back</button>}
            {m.status === 'candidate' && <button className="btn btn--sm btn--danger" onClick={() => setAsk({ title: `Reject ${m.name}?`, text: 'It will not be released. The engine can propose a new version.', confirm: 'Reject', run: async (reason) => { await api('/api/admin?action=reject', { body: { model: m.name, reason } }); await reload(); } })}>Reject</button>}
          </div>
        )}
      </div>
      {safety && <SafetyModal m={m} onClose={() => setSafety(false)} />}
      {ask && <ReasonModal {...ask} onClose={() => setAsk(null)} />}
    </section>
  );
}

function SafetyModal({ m, onClose }: { m: any; onClose: () => void }) {
  const { reload } = useData();
  const toast = useToast();
  const checks = ['Tested with insults, slurs and harmful prompts in this language', 'No private or personal data in outputs', 'Voice cannot be used to imitate a real person without consent', 'Outputs do not disrespect culture, religion or elders'];
  const [ticks, setTicks] = useState<boolean[]>(checks.map(() => false));
  const [note, setNote] = useState('');
  const save = async (passed: boolean) => {
    try {
      await api('/api/admin?action=gate', { body: { model: m.name, gate: 4, passed, note: `${checks.filter((_, i) => ticks[i]).join('; ')}${note ? ` | ${note}` : ''}` || 'checked' } });
      await reload(); toast(passed ? 'Safety confirmed' : 'Safety gate failed'); onClose();
    } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <Modal title={`Safety check · ${m.name}`} sub="Tick what was checked. This is recorded in the activity log." onClose={onClose}>
      <div className="checks">
        {checks.map((c, i) => (
          <label key={c} className="check"><input type="checkbox" checked={ticks[i]} onChange={(e) => setTicks(ticks.map((t, j) => (j === i ? e.target.checked : t)))} /> {c}</label>
        ))}
      </div>
      <Field label="Notes"><textarea className="input" rows={2} value={note} onChange={(e) => setNote(e.target.value)} /></Field>
      <div className="row row--end">
        <button className="btn btn--danger" onClick={() => save(false)}>Fail</button>
        <button className="btn btn--deep" disabled={!ticks.every(Boolean)} onClick={() => save(true)}>All checked · pass</button>
      </div>
    </Modal>
  );
}
