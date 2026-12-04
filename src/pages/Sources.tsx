import { useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, OverrideSwitch, Pill, ReasonModal, Seg } from '../ui';

export const POLICY_TEXT: Record<string, string> = {
  commercial: 'Only data and voices cleared for commercial use.',
  open: 'Commercial plus open-licence data that still needs a licence review (default).',
  all: 'Everything, including non-commercial and unlicensed data. Your lawyer should be aware.',
};

export function Licence({ l }: { l: string }) {
  const m: Record<string, [string, 'mint' | 'amber' | 'red']> = {
    yes: ['Commercial OK', 'mint'], review: ['Needs review', 'amber'], 'per-language': ['Varies by language', 'amber'], no: ['Non-commercial', 'red'],
  };
  const [t, c] = m[l] || [l, 'amber'];
  return <Pill tone={c} dot={false}>{t}</Pill>;
}

export type Ask = { title: string; text: string; confirm: string; run: (r: string) => Promise<void> } | null;

export default function Sources() {
  const { d, reload, admin } = useData();
  const [ask, setAsk] = useState<Ask>(null);
  const [kind, setKind] = useState<'all' | 'speech' | 'text' | 'provider'>('all');
  const setPolicy = (level: string) => setAsk({
    title: `Change policy to “${level}”?`, text: `${POLICY_TEXT[level]} Applies to every source, voice and model that is not switched by hand.`, confirm: 'Change policy',
    run: async (reason) => { await api('/api/admin?action=policy', { body: { level, reason } }); await reload(); },
  });
  const flip = (name: string, enabled: boolean | null) => setAsk({
    title: enabled === null ? `Let the policy decide for ${name}?` : `Switch ${name} ${enabled ? 'on' : 'off'}?`,
    text: enabled === null ? 'Your manual switch is removed; the data policy decides again.' : enabled ? 'The engine may train on and serve from this source.' : 'The engine stops using this source for training and serving. Models trained on it fail gate 1.',
    confirm: enabled === null ? 'Use policy' : enabled ? 'Switch on' : 'Switch off',
    run: async (reason) => { await api('/api/admin?action=switch', { body: { kind: 'source', name, enabled, reason } }); await reload(); },
  });
  const list = d.sources.filter((s: any) => kind === 'all' || s.kind === kind);
  return (
    <>
      <Card title="Data policy" sub="The default rule for every source. A manual switch below always wins.">
        <Seg value={d.policy} onChange={(l) => admin && l !== d.policy && setPolicy(l)} options={[['commercial', 'Commercial only'], ['open', 'Open (default)'], ['all', 'Everything']]} />
        <p className="sub" style={{ marginTop: 10 }}>{POLICY_TEXT[d.policy]}</p>
      </Card>
      <Card title="Data sources" sub="Recordings and text the engine trains on, and providers it can call. Switch any of them on or off.">
        <div style={{ marginBottom: 6 }}>
          <Seg value={kind} onChange={setKind} options={[['all', 'All'], ['speech', 'Speech'], ['text', 'Text'], ['provider', 'Providers']]} />
        </div>
        <div className="list">
          {list.map((s: any) => (
            <div className="li" key={s.name}>
              <div className="li__main">
                <div className="li__title">{s.description}</div>
                <div className="li__meta"><span className="mono">{s.name}</span> · {s.kind} · <Licence l={s.licence} /></div>
                <div className="li__why">{s.why}{s.reason ? ` — “${s.reason}” (${s.updated_by}, ${ago(s.updated_at)})` : ''}</div>
              </div>
              {admin ? <OverrideSwitch on={s.enabled} manual={s.manual} label={`Use ${s.name}`} onSet={(v) => flip(s.name, v)} /> : <Pill tone={s.enabled ? 'mint' : 'off'}>{s.enabled ? 'On' : 'Off'}</Pill>}
            </div>
          ))}
        </div>
      </Card>
      {ask && <ReasonModal {...ask} onClose={() => setAsk(null)} />}
    </>
  );
}
