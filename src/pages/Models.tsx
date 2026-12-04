import { useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, Field, Modal, Pill, ReasonModal, Seg, useToast, pct, Bar } from '../ui';
import { Ask } from './Sources';

const TASK: Record<string, string> = { detect: 'Language detection', restore: 'Tone & letter restoration', tts: 'Voice', asr: 'Speech recognition', translate: 'Translation' };
const STATUS_TONE: Record<string, 'mint' | 'amber' | 'off' | 'red' | 'deep'> = { live: 'mint', candidate: 'amber', approved: 'deep', retired: 'off', rejected: 'red' };
const SYS: Record<string, string> = { identity: 'Leave text as typed', lexicon_baseline: 'Word-list lookup', nuru_restorer: 'Nuru restorer' };

export default function Models() {
  const { d, arg, admin, me, go } = useData();
  const [f, setF] = useState('all');
  const names = Object.fromEntries(d.languages.map((l: any) => [l.code, l.name]));
  const list = d.models.filter((m: any) => f === 'all' || m.status === f || (f === 'ready' && m.all_passed && m.status !== 'live'));
  const sorted = arg ? [...list].sort((a: any, b: any) => Number(b.name === arg) - Number(a.name === arg)) : list;
  const R = d.release;
  return (
    <>
      <Card title="How a model goes live" sub="The engine's five gates (nuru/platform/gates.py). The engine checks 1, 3 and 5 itself; people decide 2 and 4; two admins approve." action={<button className="btn btn--sm" onClick={() => go('settings')}>Release rules</button>}>
        <div className="gatekey">
          {[['1', 'Data integrity', 'Provenance, licences, no train/test leakage, no open flags'],
            ['2', 'Native validation', `${R.text_min_reviewers}+ native reviewers (voices ${R.tts_min_reviewers}), mean ≥ ${R.min_mean}/5, agreement, gold checks`],
            ['3', 'Independent comparison', `Same test set as other systems, within ${pct(R.max_gap_to_best)} of the best, written error analysis`],
            ['4', 'Benchmark & safety', 'Meets the language threshold, not worse than the live model, safety checks'],
            ['5', 'Release & security', 'Signed artifact verified by the engine, rollback target, 2 admin approvals']].map(([n, t, s]) => (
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
  const [analysis, setAnalysis] = useState(false);
  const [open, setOpen] = useState<number | null>(null);
  const passed = m.gates.filter((g: any) => g.passed).length;
  const iApproved = m.approvals.some((a: any) => a.email === myEmail);
  const act = async (action: string, body: Record<string, unknown>, msg: string) => {
    try { await api(`/api/admin?action=${action}`, { body: { model: m.name, ...body } }); await reload(); toast(msg); } catch (x) { toast((x as Error).message, 'err'); }
  };
  const g3 = m.gates[2];
  const systems = g3.evidence && Object.values(g3.evidence).find((x: any) => x && typeof x === 'object' && x.best) as any;
  return (
    <section className={`card mcard ${highlight ? 'mcard--hl' : ''}`}>
      <div className="spread wrap-sm">
        <div>
          <div className="li__title" style={{ fontSize: 15 }}>{TASK[m.task] || m.task} · {lang} <Pill tone={STATUS_TONE[m.status]}>{m.status}</Pill></div>
          <div className="li__meta mono">{m.name} · {m.version} · from {m.proposed_by} · {ago(m.created_at)}</div>
        </div>
        <div className="mscore"><Bar v={m.value ?? 0} tone={m.gates[3].passed ? undefined : 'amber'} /><b>{pct(m.value)}</b><span>{m.metric}</span></div>
      </div>
      <ol className="gates">
        {m.gates.map((g: any) => (
          <li key={g.gate} className={g.passed ? 'ok' : ''} onClick={() => setOpen(open === g.gate ? null : g.gate)} role="button" tabIndex={0}>
            <em>{g.passed ? '✓' : g.gate}</em>
            <div><b>{g.name}</b><span>{g.detail}</span></div>
          </li>
        ))}
      </ol>
      {open === 3 && (
        <div className="gatebox">
          <b>Comparison on the same test set</b>
          {systems ? (
            <table className="tbl"><tbody>
              <tr><td>Best system</td><td>{SYS[systems.best] || systems.best} · {pct(systems.best_score)}</td></tr>
              <tr><td>This model</td><td>{pct(systems.candidate)} · gap {pct(systems.gap)}</td></tr>
              <tr><td>Test set</td><td className="mono">{systems.test_set || '—'}</td></tr>
            </tbody></table>
          ) : <p className="sub">The engine has not sent its comparison yet.</p>}
          {g3.evidence?.systems && (
            <table className="tbl"><tbody>
              {Object.entries(g3.evidence.systems as Record<string, number>).sort((a, b) => b[1] - a[1]).map(([k, v]) => (
                <tr key={k}><td>{SYS[k] || k}</td><td><b>{pct(v)}</b></td></tr>
              ))}
            </tbody></table>
          )}
          {Array.isArray(g3.evidence?.error_examples) && g3.evidence.error_examples.length > 0 && (
            <>
              <b>Most frequent differences on the test set (from the engine)</b>
              <ul className="ex">{g3.evidence.error_examples.map((e: string) => <li key={e} className="mono">{e}</li>)}</ul>
              <p className="hint">Check each with a native speaker: sometimes the test text is wrong and Nuru is right.</p>
            </>
          )}
          <b>Error analysis</b>
          <p className="sub" style={{ whiteSpace: 'pre-wrap' }}>{g3.evidence?.error_analysis || 'Not written yet. Describe what the model gets wrong, for which words, and why.'}</p>
          {admin && <button className="btn btn--sm" onClick={() => setAnalysis(true)}>{g3.evidence?.error_analysis ? 'Edit analysis' : 'Write analysis'}</button>}
        </div>
      )}
      {open && open !== 3 && m.gates[open - 1].evidence && (
        <div className="gatebox"><b>Evidence</b><pre className="code code--log">{JSON.stringify(m.gates[open - 1].evidence, null, 2)}</pre></div>
      )}
      <div className="spread wrap-sm">
        <span className="muted">{passed}/5 gates passed{m.status === 'candidate' && ' · tap a gate for details'}</span>
        {admin && (
          <div className="row">
            {!m.gates[1].passed && <button className="btn btn--sm" onClick={() => go('review', m.language)}>Get native review</button>}
            {!m.gates[2].passed && <button className="btn btn--sm" onClick={() => { setOpen(3); setAnalysis(true); }}>Error analysis</button>}
            {m.status !== 'live' && m.status !== 'rejected' && <button className="btn btn--sm" onClick={() => setSafety(true)}>{m.gates[3].evidence?.safety ? 'Redo safety checks' : 'Safety checks'}</button>}
            {m.status !== 'live' && m.status !== 'rejected' && !iApproved && <button className="btn btn--sm" onClick={() => act('approve', {}, 'Approved')}>Approve</button>}
            {m.status !== 'live' && <button className="btn btn--sm btn--mint" disabled={!m.all_passed} title={m.all_passed ? '' : 'All 5 gates must pass first'} onClick={() => act('promote', {}, `${m.name} is live`)}>Release</button>}
            {m.status === 'live' && <button className="btn btn--sm btn--danger" onClick={() => setAsk({ title: `Roll back ${m.name}?`, text: 'The engine stops using it on its next config pull. The previous live model (if any) comes back.', confirm: 'Roll back', run: async (reason) => { await api('/api/admin?action=rollback', { body: { model: m.name, reason } }); await reload(); } })}>Roll back</button>}
            {m.status === 'candidate' && <button className="btn btn--sm btn--danger" onClick={() => setAsk({ title: `Reject ${m.name}?`, text: 'The engine will stop using it at once and it can never be released. The engine can propose a new version.', confirm: 'Reject', run: async (reason) => { await api('/api/admin?action=reject', { body: { model: m.name, reason } }); await reload(); } })}>Reject</button>}
          </div>
        )}
      </div>
      {safety && <SafetyModal m={m} onClose={() => setSafety(false)} />}
      {analysis && <AnalysisModal m={m} onClose={() => setAnalysis(false)} />}
      {ask && <ReasonModal {...ask} onClose={() => setAsk(null)} />}
    </section>
  );
}

function AnalysisModal({ m, onClose }: { m: any; onClose: () => void }) {
  const { reload } = useData();
  const toast = useToast();
  const [t, setT] = useState<string>(m.error_analysis || '');
  return (
    <Modal title={`Error analysis · ${m.name}`} sub="Gate 3 needs a written analysis, not just a number. What does it get wrong, for which words, and why? Use native reviewers' corrections." onClose={onClose} wide>
      <Field label="Analysis"><textarea className="input" rows={8} value={t} onChange={(e) => setT(e.target.value)} placeholder="e.g. Most errors are low vs mid tone on pronouns (o/ó). Loanwords lose tone marks. Underdots are almost always right." /></Field>
      <div className="row row--end">
        <button className="btn" onClick={onClose}>Cancel</button>
        <button className="btn btn--deep" disabled={t.trim().length < 30} onClick={async () => {
          try { await api('/api/admin?action=analysis', { body: { model: m.name, text: t } }); await reload(); toast('Analysis saved'); onClose(); } catch (x) { toast((x as Error).message, 'err'); }
        }}>Save</button>
      </div>
    </Modal>
  );
}

function SafetyModal({ m, onClose }: { m: any; onClose: () => void }) {
  const { reload } = useData();
  const toast = useToast();
  const checks = m.task === 'tts'
    ? ['Cannot be used to imitate a real person without their consent', 'Speaker gave consent for this voice', 'Tested with insults and harmful text in this language', 'Sounds respectful (greetings, elders, religion)']
    : ['Tested with insults, slurs and harmful text in this language', 'No private or personal data in outputs', 'Does not change meaning (only spelling and tones)', 'Respects culture, religion and elders'];
  const [ticks, setTicks] = useState<boolean[]>(checks.map(() => false));
  const [note, setNote] = useState('');
  const save = async (passed: boolean) => {
    try {
      await api('/api/admin?action=gate', { body: { model: m.name, gate: 4, passed, note: `${checks.filter((_, i) => ticks[i]).join('; ')}${note ? ` | ${note}` : ''}` || 'checked' } });
      await reload(); toast(passed ? 'Safety checks recorded' : 'Safety failure recorded'); onClose();
    } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <Modal title={`Safety checks · ${m.name}`} sub="Part of gate 4. Tick what was actually checked; it is recorded in the activity log." onClose={onClose}>
      <div className="checks">
        {checks.map((c, i) => <label key={c} className="check"><input type="checkbox" checked={ticks[i]} onChange={(e) => setTicks(ticks.map((t, j) => (j === i ? e.target.checked : t)))} /> {c}</label>)}
      </div>
      <Field label="Notes"><textarea className="input" rows={2} value={note} onChange={(e) => setNote(e.target.value)} /></Field>
      <div className="row row--end">
        <button className="btn btn--danger" onClick={() => save(false)}>Record a failure</button>
        <button className="btn btn--deep" disabled={!ticks.every(Boolean)} onClick={() => save(true)}>All checked · pass</button>
      </div>
    </Modal>
  );
}
