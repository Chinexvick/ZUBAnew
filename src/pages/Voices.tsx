import { useState } from 'react';
import { useData } from '../App';
import { api } from '../api';
import { Card, Empty, OverrideSwitch, Pill, ReasonModal, Seg, useToast } from '../ui';
import { Licence, Ask } from './Sources';

const STATUS: [string, string][] = [['planned', 'Planned'], ['training', 'Training'], ['trained', 'Trained'], ['in_review', 'In review'], ['live', 'Live'], ['retired', 'Retired']];
const TONE: Record<string, 'mint' | 'amber' | 'off' | 'deep' | ''> = { planned: '', training: 'amber', trained: 'deep', in_review: 'amber', live: 'mint', retired: 'off' };

export default function Voices() {
  const { d, reload, admin, go } = useData();
  const toast = useToast();
  const [ask, setAsk] = useState<Ask>(null);
  const [f, setF] = useState('all');
  const names = Object.fromEntries(d.languages.map((l: any) => [l.code, l.name]));
  const defaults = Object.fromEntries(d.lang_settings.map((l: any) => [l.code, l.default_voice]));
  const list = d.voices.filter((v: any) => f === 'all' || v.status === f);
  const flip = (v: any, enabled: boolean | null) => setAsk({
    title: enabled === null ? `Let the policy decide for ${v.name}?` : `Switch ${v.name} ${enabled ? 'on' : 'off'}?`,
    text: enabled ? 'This voice can be used even if its source licence is not cleared by the policy.' : enabled === false ? 'Nobody will hear this voice until it is switched back on.' : 'The data policy decides again.',
    confirm: enabled === null ? 'Use policy' : enabled ? 'Switch on' : 'Switch off',
    run: async (reason) => { await api('/api/admin?action=switch', { body: { kind: 'item', name: v.key, enabled, reason } }); await reload(); },
  });
  const status = async (v: any, s: string) => {
    try { await api('/api/admin?action=voice', { body: { name: v.name, status: s } }); await reload(); toast(`${v.name}: ${s.replace('_', ' ')}`); } catch (x) { toast((x as Error).message, 'err'); }
  };
  const train = async (v: any) => {
    try {
      await api('/api/admin?action=job.create', { body: { kind: 'voice', language: v.language, title: `Train voice ${v.name}`, params: { voice: v.name, speaker: v.speaker, source: v.source } } });
      await api('/api/admin?action=voice', { body: { name: v.name, status: 'training' } });
      await reload(); toast('Training queued');
    } catch (x) { toast((x as Error).message, 'err'); }
  };
  const makeDefault = async (v: any) => {
    try { await api('/api/admin?action=lang', { body: { code: v.language, patch: { default_voice: v.name } } }); await reload(); toast(`Default ${names[v.language]} voice set`); } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <>
      <Card title="Voice library" sub="Every Nuru voice, made from real native speakers. Switch voices on or off, train them, listen and pick the default per language.">
        <Seg value={f} onChange={setF} options={[['all', 'All'], ...STATUS]} />
        <div className="vgrid">
          {list.map((v: any) => (
            <div className="vcard" key={v.name}>
              <div className="spread">
                <div>
                  <div className="vcard__name">{v.name}</div>
                  <div className="li__meta">{names[v.language] || v.language} · speaker {v.speaker || '—'}</div>
                </div>
                {admin ? <OverrideSwitch on={v.enabled} manual={v.manual} label={`Use ${v.name}`} onSet={(x) => flip(v, x)} /> : <Pill tone={v.enabled ? 'mint' : 'off'}>{v.enabled ? 'On' : 'Off'}</Pill>}
              </div>
              <div className="row" style={{ margin: '10px 0' }}>
                <Pill tone={TONE[v.status]}>{STATUS.find((s) => s[0] === v.status)?.[1]}</Pill>
                <Licence l={v.licence} />
                {defaults[v.language] === v.name && <Pill tone="deep" dot={false}>Default</Pill>}
              </div>
              <div className="kv kv--sm">
                <span>Source</span><b className="mono">{v.source}</b>
                <span>Recordings</span><b>{v.minutes} min{v.metrics?.train_clips ? ` · ${v.metrics.train_clips} clips` : ''}</b>
                {v.metrics?.mos && <><span>Naturalness</span><b>{Number(v.metrics.mos).toFixed(2)} / 5</b></>}
              </div>
              {v.has_sample ? <audio controls preload="none" src={`/api/review?action=voice-sample&name=${encodeURIComponent(v.name)}`} /> : <p className="hint">No sample yet. One appears after training.</p>}
              <div className="li__why">{v.why}</div>
              {admin && (
                <div className="row" style={{ marginTop: 10 }}>
                  {['planned', 'trained'].includes(v.status) && <button className="btn btn--sm btn--mint" onClick={() => train(v)}>{v.status === 'planned' ? 'Train now' : 'Retrain'}</button>}
                  {v.status === 'trained' && <button className="btn btn--sm" onClick={() => status(v, 'in_review')}>Send to native review</button>}
                  {v.status === 'in_review' && <button className="btn btn--sm" onClick={() => go('review', v.language)}>Open review</button>}
                  {defaults[v.language] !== v.name && <button className="btn btn--sm" onClick={() => makeDefault(v)}>Make default</button>}
                  <select className="input input--sm" value={v.status} onChange={(e) => status(v, e.target.value)} aria-label="Status">
                    {STATUS.map(([k, l]) => <option key={k} value={k}>{l}</option>)}
                  </select>
                </div>
              )}
            </div>
          ))}
        </div>
        {!list.length && <Empty title="No voices here">Voices appear when the engine trains them, or queue one from a language.</Empty>}
      </Card>
      <Card title="Make a new voice" sub="Pick a language with studio recordings, then queue training. The engine registers the voice here when it finishes.">
        <button className="btn btn--deep" onClick={() => go('languages')}>Choose a language</button>
      </Card>
      {ask && <ReasonModal {...ask} onClose={() => setAsk(null)} />}
    </>
  );
}
