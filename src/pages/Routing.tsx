import { useMemo, useState } from 'react';
import { useData } from '../App';
import { api } from '../api';
import { Card, Field, Icon, Pill, Seg, Slider, Switch, useToast } from '../ui';

// Only what the engine serves today (serve/app.py, serve/text_api.py)
const TASKS: [string, string, string][] = [
  ['tts', 'Voice (text to speech)', 'Who speaks when a learner presses play.'],
  ['restore', 'Tone restoration', 'Who adds missing tone marks.'],
  ['detect', 'Language detection', 'Who works out which language was typed.'],
];
const MODES: [string, string][] = [['fast', 'Fast'], ['balanced', 'Balanced'], ['high_accuracy', 'Most accurate']];
const MODE_TEXT: Record<string, string> = {
  fast: 'Only the first engine. Quickest and cheapest.',
  balanced: 'First engine; asks the next one only when unsure.',
  high_accuracy: 'Asks up to three engines at once and picks the best answer.',
};

export default function Routing() {
  const { d, reload, admin, go } = useData();
  const toast = useToast();
  const [r, setR] = useState<any>(() => JSON.parse(JSON.stringify(d.routing)));
  const dirty = useMemo(() => JSON.stringify(r) !== JSON.stringify(d.routing), [r, d.routing]);
  const prov = Object.fromEntries(d.providers.map((p: any) => [p.id, p]));
  const label = (e: string) => (e === 'nuru' ? 'Nuru (our own models)' : prov[e]?.label || e);
  const enginesFor = (t: string) => ['nuru', ...d.providers.filter((p: any) => p.adapter && (p.tasks || []).includes(t)).map((p: any) => p.id)];
  const set = (task: string, patch: any) => setR((x: any) => ({ ...x, [task]: { ...x[task], ...patch } }));
  const move = (task: string, i: number, dir: -1 | 1) => {
    const o = [...r[task].order];
    const j = i + dir;
    if (j < 0 || j >= o.length) return;
    [o[i], o[j]] = [o[j], o[i]];
    set(task, { order: o });
  };
  const toggle = (task: string, e: string, on: boolean) => set(task, { order: on ? [...r[task].order, e] : r[task].order.filter((x: string) => x !== e) });
  const save = async () => {
    try { await api('/api/admin?action=routing', { body: { routing: r } }); await reload(); toast('Routing saved. The engine applies it on its next config pull.'); } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <>
      <Card title="How Nuru picks an engine" sub="For each request, the engine tries engines in your order. Our own models come first; providers are fallbacks. Engines without a key are skipped.">
        <p className="sub">An engine that fails {r.breaker_failures} times in a row is rested for {r.breaker_cooldown_s} seconds, so an outage never stops learners.</p>
      </Card>
      {TASKS.map(([t, title, sub]) => (
        <Card key={t} title={title} sub={sub}>
          <Field label="Mode" hint={MODE_TEXT[r[t].mode]}><Seg value={r[t].mode} onChange={(v) => admin && set(t, { mode: v })} options={MODES as [string, string][]} /></Field>
          <Field label="Time limit"><Slider value={r[t].deadline_ms} min={200} max={t === 'tts' || t === 'asr' ? 20000 : 8000} step={100} onChange={(v) => admin && set(t, { deadline_ms: v })} fmt={(v) => `${(v / 1000).toFixed(1)} s`} /></Field>
          <div className="label">Engines, in order</div>
          <div className="order">
            {r[t].order.map((e: string, i: number) => {
              const p = prov[e];
              const missing = e !== 'nuru' && !p?.configured;
              const off = e !== 'nuru' && p && !p.enabled;
              return (
                <div className="order__row" key={e}>
                  <em>{i + 1}</em>
                  <div className="li__main"><b>{label(e)}</b>{missing && <span className="warn"> · no key</span>}{off && <span className="warn"> · switched off</span>}</div>
                  {admin && (
                    <div className="row">
                      <button className="icon-btn" aria-label="Move up" disabled={i === 0} onClick={() => move(t, i, -1)}><Icon n="up" size={16} /></button>
                      <button className="icon-btn" aria-label="Move down" disabled={i === r[t].order.length - 1} onClick={() => move(t, i, 1)}><Icon n="down" size={16} /></button>
                      <Switch on label={`Use ${label(e)}`} onChange={() => toggle(t, e, false)} disabled={r[t].order.length === 1} />
                    </div>
                  )}
                </div>
              );
            })}
            {admin && enginesFor(t).filter((e) => !r[t].order.includes(e)).map((e) => (
              <div className="order__row order__row--off" key={e}>
                <em>–</em>
                <div className="li__main">{label(e)}{e !== 'nuru' && !prov[e]?.configured && <span className="warn"> · no key</span>}</div>
                <Switch on={false} label={`Use ${label(e)}`} onChange={() => toggle(t, e, true)} />
              </div>
            ))}
          </div>
        </Card>
      ))}
      <Card title="Advanced" sub="Leave these alone unless you know you need them.">
        <Field label="Ask a second engine when confidence is below" hint="Balanced mode only."><Slider value={r.second_opinion_below} min={0} max={1} step={0.05} onChange={(v) => admin && setR({ ...r, second_opinion_below: v })} fmt={(v) => `${Math.round(v * 100)}%`} /></Field>
        <Field label="Time kept for the first engine" hint="The rest is kept for a fallback."><Slider value={r.primary_share} min={0.1} max={0.95} step={0.05} onChange={(v) => admin && setR({ ...r, primary_share: v })} fmt={(v) => `${Math.round(v * 100)}%`} /></Field>
        <Field label="Confidence kept when engines disagree"><Slider value={r.disagreement_penalty} min={0} max={1} step={0.05} onChange={(v) => admin && setR({ ...r, disagreement_penalty: v })} fmt={(v) => `${Math.round(v * 100)}%`} /></Field>
        <Field label="Failures before resting an engine"><Slider value={r.breaker_failures} min={1} max={10} step={1} onChange={(v) => admin && setR({ ...r, breaker_failures: v })} /></Field>
        <Field label="Rest time"><Slider value={r.breaker_cooldown_s} min={5} max={900} step={5} onChange={(v) => admin && setR({ ...r, breaker_cooldown_s: v })} fmt={(v) => `${v} s`} /></Field>
      </Card>
      <p className="sub">Speech recognition and translation are not served by the engine yet, so they have no routing. Providers appear here once the engine has an adapter for them. Missing keys? <button className="link" onClick={() => go('keys')}>Add API keys</button> · {d.providers.filter((p: any) => p.configured).length} of {d.providers.length} set. <Pill dot={false}>Changes reach the engine within a minute</Pill></p>
      {admin && dirty && (
        <div className="savebar"><span>You have unsaved routing changes.</span><div className="row"><button className="btn btn--sm" onClick={() => setR(JSON.parse(JSON.stringify(d.routing)))}>Undo</button><button className="btn btn--sm btn--mint" onClick={save}>Save routing</button></div></div>
      )}
    </>
  );
}
