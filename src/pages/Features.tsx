import { useMemo, useState } from 'react';
import { useData } from '../App';
import { api } from '../api';
import { Card, Slider, Switch, useToast } from '../ui';

type Spec = { k: string; t: string; s: string; type: 'bool' } | { k: string; t: string; s: string; type: 'num'; min: number; max: number; step: number; fmt?: (v: number) => string };
const P = (v: number) => `${Math.round(v * 100)}%`;
const GROUPS: { title: string; sub: string; items: Spec[] }[] = [
  { title: 'Public access', sub: 'Who outside the team can use Nuru.', items: [
    { k: 'api_public', t: 'Nuru API open to developers', s: 'Off = "not available to the public yet". Turn on only when billing and limits are ready.', type: 'bool' },
    { k: 'waitlist_open', t: 'Waitlist sign-ups', s: 'People can join the waitlist on zualingo.app.', type: 'bool' },
  ] },
  { title: 'Zualingo app', sub: 'What learners get inside the app.', items: [
    { k: 'app_voice', t: 'Nuru voice in the app', s: 'Learners hear native voices. Off = text only, everywhere.', type: 'bool' },
    { k: 'app_text_ai', t: 'Nuru chat & lessons', s: 'AI answers, explanations and generated lessons.', type: 'bool' },
    { k: 'maintenance', t: 'Maintenance mode', s: 'The app shows a "back soon" message instead of Nuru.', type: 'bool' },
  ] },
  { title: 'Privacy & safety', sub: 'How Nuru treats people and their data.', items: [
    { k: 'safety_filter', t: 'Safety filter', s: 'Blocks harmful, hateful and sexual content in every language.', type: 'bool' },
    { k: 'store_user_audio', t: 'Keep learners’ recordings', s: 'Off = recordings are deleted right after use. On only with clear consent.', type: 'bool' },
    { k: 'show_engine_names', t: 'Show which engine answered', s: 'Shows "9jaLingo", "Nuru" etc. to developers. Usually off.', type: 'bool' },
    { k: 'log_retention_days', t: 'Keep request logs for', s: 'Older logs are deleted automatically.', type: 'num', min: 1, max: 365, step: 1, fmt: (v) => `${v} days` },
  ] },
  { title: 'Limits', sub: 'Protects cost and stops abuse.', items: [
    { k: 'rate_limit_per_min', t: 'Requests per minute, per user', s: 'Extra requests wait.', type: 'num', min: 5, max: 1000, step: 5 },
    { k: 'max_text_chars', t: 'Longest text per request', s: 'Characters.', type: 'num', min: 100, max: 10000, step: 100 },
  ] },
  { title: 'Quality bars', sub: 'What a model must reach before it can be released.', items: [
    { k: 'min_reviewers', t: 'Native reviewers needed', s: 'Different native speakers who must check a model.', type: 'num', min: 1, max: 5, step: 1 },
    { k: 'review_pass_rate', t: 'Reviewer pass mark', s: 'Share of answers that must be "correct".', type: 'num', min: 0.5, max: 1, step: 0.01, fmt: P },
    { k: 'voice_min_mos', t: 'Voice naturalness needed', s: 'Average star rating from native listeners.', type: 'num', min: 1, max: 5, step: 0.1, fmt: (v) => `${v.toFixed(1)} ★` },
    { k: 'eval_min_restore', t: 'Tone restoration test score', s: 'Word accuracy on held-out text.', type: 'num', min: 0.5, max: 1, step: 0.01, fmt: P },
    { k: 'eval_min_detect', t: 'Language detection test score', s: 'Sentence accuracy.', type: 'num', min: 0.5, max: 1, step: 0.01, fmt: P },
  ] },
];

export default function Features() {
  const { d, reload, admin } = useData();
  const toast = useToast();
  const [f, setF] = useState<Record<string, any>>({ ...d.features });
  const changed = useMemo(() => Object.fromEntries(Object.entries(f).filter(([k, v]) => d.features[k] !== v)), [f, d.features]);
  const n = Object.keys(changed).length;
  const save = async (patch: Record<string, unknown>) => {
    try { await api('/api/admin?action=features', { body: { patch } }); await reload(); toast('Saved. The app and engine pick it up within a minute.'); } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <>
      {GROUPS.map((g) => (
        <Card key={g.title} title={g.title} sub={g.sub}>
          <div className="ctl">
            {g.items.map((it) => (
              <div className={`ctl__row ${it.type === 'num' ? 'ctl__row--col' : ''}`} key={it.k}>
                <div><b>{it.t}</b><span>{it.s}</span></div>
                {it.type === 'bool' ? (
                  <Switch size="lg" on={!!f[it.k]} disabled={!admin} label={it.t} onChange={(v) => { setF({ ...f, [it.k]: v }); save({ [it.k]: v }); }} />
                ) : (
                  <Slider value={Number(f[it.k])} min={it.min} max={it.max} step={it.step} onChange={(v) => admin && setF({ ...f, [it.k]: v })} fmt={it.fmt} />
                )}
              </div>
            ))}
          </div>
        </Card>
      ))}
      {admin && n > 0 && (
        <div className="savebar">
          <span>{n} unsaved change{n > 1 ? 's' : ''}</span>
          <div className="row"><button className="btn btn--sm" onClick={() => setF({ ...d.features })}>Undo</button><button className="btn btn--sm btn--mint" onClick={() => save(changed)}>Save</button></div>
        </div>
      )}
    </>
  );
}
