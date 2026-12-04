import { useMemo, useState } from 'react';
import { useData } from '../App';
import { api } from '../api';
import { Card, Seg, Slider, Switch, useToast } from '../ui';

type Num = { k: string; t: string; s: string; min: number; max: number; step: number; fmt?: (v: number) => string };
const P = (v: number) => `${Math.round(v * 1000) / 10}%`;

// Same keys and safe ranges as the engine (nuru/config.py QC_BOUNDS, control.training_defaults, quarantine.upload_limits)
const QC: Num[] = [
  { k: 'min_snr_db', t: 'Cleanest audio required', s: 'Signal-to-noise. Higher = only very clean recordings are kept.', min: 10, max: 50, step: 1, fmt: (v) => `${v} dB` },
  { k: 'min_bandwidth_hz', t: 'Sound quality (bandwidth)', s: 'Rejects phone-quality or muffled audio below this.', min: 3000, max: 12000, step: 500, fmt: (v) => `${(v / 1000).toFixed(1)} kHz` },
  { k: 'min_sec', t: 'Shortest clip', s: 'Shorter clips are dropped.', min: 0.5, max: 5, step: 0.1, fmt: (v) => `${v.toFixed(1)} s` },
  { k: 'max_sec', t: 'Longest clip', s: 'Longer recordings are split at pauses.', min: 5, max: 40, step: 1, fmt: (v) => `${v} s` },
  { k: 'max_clip_ratio', t: 'Distortion allowed', s: 'Share of samples that may hit full volume.', min: 0, max: 0.01, step: 0.0005, fmt: P },
  { k: 'loudness_lufs', t: 'Target loudness', s: 'Every clip is levelled to this.', min: -30, max: -14, step: 1, fmt: (v) => `${v} LUFS` },
  { k: 'rate_z_max', t: 'Speaking-speed outliers', s: 'Clips this far from a speaker’s normal pace are dropped (usually wrong text).', min: 2, max: 6, step: 0.5, fmt: (v) => `${v}σ` },
  { k: 'max_lead_silence', t: 'Silence before speech', s: 'Clips that start with longer silence are dropped.', min: 0.5, max: 10, step: 0.5, fmt: (v) => `${v} s` },
  { k: 'min_voice_minutes', t: 'Minutes needed for a voice', s: 'Speakers with less clean audio are flagged as too small.', min: 10, max: 300, step: 5, fmt: (v) => `${v} min` },
  { k: 'val_fraction', t: 'Held back for testing', s: 'Share of each voice kept out of training to test it.', min: 0.01, max: 0.2, step: 0.01, fmt: P },
];
const TRAIN: Num[] = [
  { k: 'epochs', t: 'Training rounds (epochs)', s: 'More rounds learn more but can over-fit small voices.', min: 1, max: 60, step: 1 },
  { k: 'adapt_epochs', t: 'Language-adaptation rounds', s: 'First teach the model the language from all native speakers.', min: 1, max: 10, step: 1 },
  { k: 'batch_size', t: 'Batch size', s: 'Clips per step. Lower if the GPU runs out of memory.', min: 1, max: 32, step: 1 },
  { k: 'grad_accum', t: 'Gradient accumulation', s: 'Steps combined into one update (batch × this = effective batch).', min: 1, max: 64, step: 1 },
  { k: 'lr', t: 'Learning rate', s: 'How big each learning step is.', min: 0.000001, max: 0.0001, step: 0.000001, fmt: (v) => v.toExponential(1) },
  { k: 'warmup_steps', t: 'Warm-up steps', s: 'Gentle start before full learning rate.', min: 0, max: 2000, step: 10 },
  { k: 'eval_every_steps', t: 'Check quality every', s: 'Steps between quality checks; the best checkpoint is kept.', min: 20, max: 5000, step: 20, fmt: (v) => `${v} steps` },
  { k: 'max_audio_sec', t: 'Longest clip in training', s: 'Longer clips are skipped while training.', min: 5, max: 40, step: 1, fmt: (v) => `${v} s` },
];
const RELEASE: Num[] = [
  { k: 'text_min_reviewers', t: 'Native reviewers for text models', s: 'Independent native speakers needed (gate 2).', min: 1, max: 20, step: 1 },
  { k: 'tts_min_reviewers', t: 'Native listeners for voices', s: 'The engine’s default is 10 for voices.', min: 1, max: 50, step: 1 },
  { k: 'min_mean', t: 'Lowest average native score', s: 'Out of 5 (correct = 5, fixed = 3, wrong = 1, or star rating).', min: 1, max: 5, step: 0.1, fmt: (v) => `${v.toFixed(1)} / 5` },
  { k: 'max_spread', t: 'Most disagreement allowed', s: 'Spread between reviewers’ averages; above it, adjudicate first.', min: 0.1, max: 4, step: 0.05, fmt: (v) => v.toFixed(2) },
  { k: 'gold_min', t: 'Gold-check pass rate', s: 'On items we know are right, reviewers must agree this often.', min: 0, max: 1, step: 0.05, fmt: P },
  { k: 'max_gap_to_best', t: 'Allowed gap to the best system', s: 'Gate 3: how far behind the best compared system a model may be.', min: 0, max: 0.2, step: 0.005, fmt: P },
  { k: 'bench_min_restore', t: 'Tone restoration threshold', s: 'Gate 4 default word accuracy (each language can set its own).', min: 0.5, max: 1, step: 0.01, fmt: P },
  { k: 'bench_min_detect', t: 'Language detection threshold', s: 'Gate 4 sentence accuracy.', min: 0.5, max: 1, step: 0.01, fmt: P },
  { k: 'regression_tolerance', t: 'Regression tolerance', s: 'How much worse other languages may get (multi-language models).', min: 0, max: 0.05, step: 0.001, fmt: P },
];
const FORMATS = ['wav', 'flac', 'ogg', 'mp3', 'mp4', 'webm'];

export default function EngineSettings() {
  const { d } = useData();
  const [tab, setTab] = useState<'qc' | 'training' | 'text' | 'uploads' | 'release'>('qc');
  return (
    <>
      <div className="note note--mint">These settings are read by the engine on every config pull. Each one has a safe range built into the engine itself, so nothing here can push it outside safe limits.</div>
      <Seg value={tab} onChange={setTab} options={[['qc', 'Recording quality'], ['training', 'Voice training'], ['text', 'Text engine'], ['uploads', 'Uploads'], ['release', 'Release rules']]} />
      {tab === 'qc' && <Section key="qc" section="qc" title="Recording quality rules" sub="Applied when the engine builds a dataset. Every rejected clip is logged with its reason." items={QC} values={d.engine.qc || {}} />}
      {tab === 'training' && <Training />}
      {tab === 'text' && <Section key="text" section="text" title="Language detection" sub="When the input is too short, the engine marks its guess as unreliable so the app can ask the learner."
        items={[{ k: 'detect_min_words', t: 'Fewest words for a reliable guess', s: 'Shorter input is marked unreliable.', min: 1, max: 10, step: 1 },
                { k: 'detect_min_letters', t: 'Fewest letters for a reliable guess', s: 'Shorter input is marked unreliable.', min: 1, max: 60, step: 1 }]} values={d.engine.text || {}} />}
      {tab === 'uploads' && <Uploads />}
      {tab === 'release' && <Section key="release" section="release" title="Release rules" sub="The numbers the engine’s five gates use. Raising them makes releases stricter." items={RELEASE} values={d.release || {}} />}
    </>
  );
}

function Section({ section, title, sub, items, values, extra }: { section: string; title: string; sub: string; items: Num[]; values: Record<string, any>; extra?: React.ReactNode }) {
  const { reload, admin } = useData();
  const toast = useToast();
  const [v, setV] = useState<Record<string, any>>({ ...values });
  const changed = useMemo(() => Object.fromEntries(Object.entries(v).filter(([k, x]) => values[k] !== x)), [v, values]);
  const n = Object.keys(changed).length;
  const save = async () => {
    try {
      await api(section === 'release' ? '/api/admin?action=release' : '/api/admin?action=engine', { body: section === 'release' ? { patch: changed } : { section, patch: changed } });
      await reload(); toast('Saved. The engine applies it on its next config pull.');
    } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <Card title={title} sub={sub}>
      <div className="ctl">
        {extra}
        {items.map((it) => (
          <div className="ctl__row ctl__row--col" key={it.k}>
            <div><b>{it.t}</b><span>{it.s}</span></div>
            <Slider value={Number(v[it.k] ?? it.min)} min={it.min} max={it.max} step={it.step} onChange={(x) => admin && setV({ ...v, [it.k]: x })} fmt={it.fmt} />
          </div>
        ))}
      </div>
      {admin && n > 0 && (
        <div className="savebar"><span>{n} unsaved change{n > 1 ? 's' : ''}</span>
          <div className="row"><button className="btn btn--sm" onClick={() => setV({ ...values })}>Undo</button><button className="btn btn--sm btn--mint" onClick={save}>Save</button></div></div>
      )}
    </Card>
  );
}

function Training() {
  const { d, reload, admin } = useData();
  const toast = useToast();
  const t = d.engine.training || {};
  const set = async (patch: Record<string, unknown>, msg: string) => {
    try { await api('/api/admin?action=engine', { body: { section: 'training', patch } }); await reload(); toast(msg); } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <>
      <Card title="Base model" sub="Every Nuru voice starts from this model, then learns the language and the speaker.">
        <Seg value={t.base_model} onChange={(v) => admin && v !== t.base_model && set({ base_model: v }, 'Base model saved')}
          options={[['Qwen/Qwen3-TTS-12Hz-1.7B-Base', 'Large 1.7B (best quality)'], ['Qwen/Qwen3-TTS-12Hz-0.6B-Base', 'Small 0.6B (faster, smaller GPU)']]} />
        <div className="ctl" style={{ marginTop: 10 }}>
          <div className="ctl__row">
            <div><b>Teach the language first</b><span>Learn from all native speakers of the language before the single voice. Recommended.</span></div>
            <Switch size="lg" on={t.adapt !== false} disabled={!admin} label="Language adaptation" onChange={(v) => set({ adapt: v }, v ? 'Language adaptation on' : 'Language adaptation off')} />
          </div>
        </div>
      </Card>
      <Section key="training" section="training" title="Training defaults" sub="Used by every voice job unless the job sets its own value." items={TRAIN} values={t} />
    </>
  );
}

function Uploads() {
  const { d, reload, admin } = useData();
  const toast = useToast();
  const u = d.engine.uploads || {};
  const fmts: string[] = u.formats || FORMATS;
  const toggle = async (f: string, on: boolean) => {
    const next = on ? [...fmts, f] : fmts.filter((x) => x !== f);
    try { await api('/api/admin?action=engine', { body: { section: 'uploads', patch: { formats: next } } }); await reload(); toast('Saved'); } catch (x) { toast((x as Error).message, 'err'); }
  };
  return (
    <>
      <Card title="Allowed file types" sub="Every upload is opened in a locked-down sandbox and checked by its real content, not its name. The engine can never accept a type outside this list.">
        <div className="ctl">
          {FORMATS.map((f) => (
            <div className="ctl__row" key={f}><div><b>{f.toUpperCase()}</b><span>{f === 'mp4' || f === 'webm' ? 'Video files (audio is extracted)' : 'Audio'}</span></div>
              <Switch on={fmts.includes(f)} disabled={!admin || (fmts.length === 1 && fmts.includes(f))} label={f} onChange={(v) => toggle(f, v)} /></div>
          ))}
        </div>
      </Card>
      <Section key="uploads" section="uploads" title="Size limits" sub="The engine’s hard maximum is 512 MB and 4 hours; you can only lower it." values={u}
        items={[{ k: 'max_mb', t: 'Largest file', s: 'Bigger files are rejected.', min: 1, max: 512, step: 1, fmt: (v) => `${v} MB` },
                { k: 'max_hours', t: 'Longest recording', s: 'Longer recordings are rejected.', min: 0.1, max: 4, step: 0.1, fmt: (v) => `${v.toFixed(1)} h` }]} />
    </>
  );
}
