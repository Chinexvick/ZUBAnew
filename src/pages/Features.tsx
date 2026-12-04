import { useMemo, useState } from 'react';
import { useData } from '../App';
import { api } from '../api';
import { Card, Slider, Switch, useToast } from '../ui';

type Spec = { k: string; t: string; s: string; type: 'bool' } | { k: string; t: string; s: string; type: 'num'; min: number; max: number; step: number; fmt?: (v: number) => string };
const P = (v: number) => `${Math.round(v * 100)}%`;
// Only switches the engine applies (serve/guard.py). Hard limits in the engine always win.
const GROUPS: { title: string; sub: string; items: Spec[] }[] = [
  { title: 'Who can use Nuru', sub: 'Applied to every request the engine receives.', items: [
    { k: 'api_public', t: 'Nuru API open to developers', s: 'Off = developer keys are refused with "not available to the public yet". Your app and team keys keep working.', type: 'bool' },
    { k: 'maintenance', t: 'Maintenance mode', s: 'The engine answers "under maintenance" to the app and developers. Internal keys still work so you can test.', type: 'bool' },
  ] },
  { title: 'Voice', sub: 'What learners hear.', items: [
    { k: 'app_voice', t: 'Nuru voice on', s: 'Off = the engine refuses to speak (text features keep working). Each language also has its own voice switch.', type: 'bool' },
    { k: 'voice_temperature', t: 'Expressiveness', s: 'Lower = steadier and more predictable. Higher = livelier but can slip.', type: 'num', min: 0.1, max: 1.5, step: 0.05, fmt: (v) => v.toFixed(2) },
  ] },
  { title: 'Limits', sub: 'Protects cost and stops abuse.', items: [
    { k: 'rate_limit_per_min', t: 'Requests per minute, per key', s: 'Extra requests get "slow down". A key can have its own limit in API clients.', type: 'num', min: 5, max: 1000, step: 5 },
    { k: 'max_text_chars', t: 'Longest text per request', s: 'Characters. The engine never accepts more than 600 for speech or 5000 for text, whatever this says.', type: 'num', min: 50, max: 5000, step: 50 },
  ] },
  { title: 'Transparency', sub: 'For developers and debugging.', items: [
    { k: 'show_engine_names', t: 'Show which engine answered', s: 'Adds the engine name (e.g. Nuru voice or 9jaLingo) to each answer.', type: 'bool' },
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
