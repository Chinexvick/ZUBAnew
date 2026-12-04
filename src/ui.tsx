import { createContext, ReactNode, useContext, useEffect, useState } from 'react';

/* ---------- icons ---------- */
export const ICONS: Record<string, string> = {
  home: 'M3 12l9-8 9 8M5 10v10h14V10',
  globe: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18',
  db: 'M4 6c0-1.7 3.6-3 8-3s8 1.3 8 3-3.6 3-8 3-8-1.3-8-3zM4 6v12c0 1.7 3.6 3 8 3s8-1.3 8-3V6M4 12c0 1.7 3.6 3 8 3s8-1.3 8-3',
  mic: 'M12 3a3 3 0 0 0-3 3v6a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM5 11a7 7 0 0 0 14 0M12 18v3',
  check: 'M9 12l2 2 4-4M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z',
  users: 'M16 19v-1a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v1M9 10a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM22 19v-1a4 4 0 0 0-3-3.9M16 4.1a3 3 0 0 1 0 5.8',
  box: 'M12 3l8 4.5v9L12 21l-8-4.5v-9L12 3zM12 12l8-4.5M12 12v9M12 12L4 7.5',
  cpu: 'M9 3v3M15 3v3M9 18v3M15 18v3M3 9h3M3 15h3M18 9h3M18 15h3M6 6h12v12H6zM10 10h4v4h-4z',
  route: 'M6 19a2 2 0 1 0 0-4 2 2 0 0 0 0 4zM18 9a2 2 0 1 0 0-4 2 2 0 0 0 0 4zM6 15V9a4 4 0 0 1 4-4h6M18 9v6a4 4 0 0 1-4 4H8',
  key: 'M15 7a4 4 0 1 1-3.9 5H3v3h3v3h3v-3h2.1A4 4 0 0 1 15 7z',
  plug: 'M8 9l-4 3 4 3M16 9l4 3-4 3M13 6l-2 12',
  sliders: 'M4 6h10M18 6h2M4 12h4M12 12h8M4 18h12M20 18h0M14 4v4M8 10v4M16 16v4',
  clock: 'M12 7v5l3 2M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z',
  shield: 'M12 3l7 3v6c0 4.5-3 7.5-7 9-4-1.5-7-4.5-7-9V6l7-3z',
  play: 'M8 5v14l11-7z',
  plus: 'M12 5v14M5 12h14',
  up: 'M12 19V5M5 12l7-7 7 7',
  down: 'M12 5v14M19 12l-7 7-7-7',
  x: 'M6 6l12 12M18 6L6 18',
  alert: 'M12 9v4M12 17h.01M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z',
  copy: 'M9 9h10v10H9zM5 15V5h10',
  star: 'M12 3l2.8 5.7 6.2.9-4.5 4.4 1.1 6.2L12 17.3 6.4 20.2l1.1-6.2L3 9.6l6.2-.9z',
};
export const Icon = ({ n, size = 18 }: { n: string; size?: number }) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden>
    <path d={ICONS[n] || ''} />
  </svg>
);

/* ---------- switch ---------- */
export function Switch({ on, onChange, disabled, label, size = 'md' }: { on: boolean; onChange?: (v: boolean) => void; disabled?: boolean; label: string; size?: 'md' | 'lg' }) {
  return (
    <button type="button" role="switch" aria-checked={on} aria-label={label} disabled={disabled}
      className={`sw ${on ? 'sw--on' : ''} sw--${size}`} onClick={() => onChange?.(!on)}>
      <i />
    </button>
  );
}

/** A switch that follows the policy until someone overrides it; shows "Reset" when overridden. */
export function OverrideSwitch({ on, manual, label, onSet }: { on: boolean; manual: boolean; label: string; onSet: (v: boolean | null) => void }) {
  return (
    <div className="ovr">
      <Switch on={on} label={label} onChange={(v) => onSet(v)} />
      <span className="ovr__tag">{manual ? <button className="link" onClick={() => onSet(null)}>Manual · reset</button> : 'Auto'}</span>
    </div>
  );
}

export const Pill = ({ tone = '', dot = true, children }: { tone?: '' | 'mint' | 'red' | 'amber' | 'off' | 'deep'; dot?: boolean; children: ReactNode }) => (
  <span className={`pill ${tone ? `pill--${tone}` : ''}`}>{dot && <i />}{children}</span>
);

export function Seg<T extends string>({ value, options, onChange }: { value: T; options: [T, string][]; onChange: (v: T) => void }) {
  return (
    <div className="seg" role="radiogroup">
      {options.map(([v, l]) => (
        <button type="button" key={v} role="radio" aria-checked={value === v} className={value === v ? 'on is-on' : ''} onClick={() => onChange(v)}>{l}</button>
      ))}
    </div>
  );
}

export const Card = ({ title, sub, action, children, className = '' }: { title?: ReactNode; sub?: ReactNode; action?: ReactNode; children?: ReactNode; className?: string }) => (
  <section className={`card ${className}`}>
    {(title || action) && (
      <div className="card__head">
        <div>{title && <h2>{title}</h2>}{sub && <p>{sub}</p>}</div>
        {action}
      </div>
    )}
    {children}
  </section>
);

export const Stat = ({ label, value, sub, tone }: { label: string; value: ReactNode; sub?: ReactNode; tone?: 'mint' | 'amber' | 'red' }) => (
  <div className={`stat ${tone ? `stat--${tone}` : ''}`}><span>{label}</span><b>{value}</b>{sub && <small>{sub}</small>}</div>
);

export const Empty = ({ title, children }: { title: string; children?: ReactNode }) => (
  <div className="empty"><b>{title}</b>{children}</div>
);

export const Bar = ({ v, tone }: { v: number; tone?: 'amber' | 'red' }) => (
  <div className={`bar ${tone ? `bar--${tone}` : ''}`}><i style={{ width: `${Math.max(0, Math.min(1, v)) * 100}%` }} /></div>
);

export function Modal({ title, sub, onClose, children, wide }: { title: string; sub?: ReactNode; onClose: () => void; children: ReactNode; wide?: boolean }) {
  useEffect(() => {
    const k = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', k);
    return () => window.removeEventListener('keydown', k);
  }, [onClose]);
  return (
    <div className="veil" onMouseDown={onClose}>
      <div className={`modal ${wide ? 'modal--wide' : ''}`} onMouseDown={(e) => e.stopPropagation()} role="dialog" aria-modal="true">
        <div className="spread" style={{ alignItems: 'flex-start' }}>
          <div><h3>{title}</h3>{sub && <p>{sub}</p>}</div>
          <button className="icon-btn" aria-label="Close" onClick={onClose}><Icon n="x" /></button>
        </div>
        {children}
      </div>
    </div>
  );
}

export function Drawer({ title, sub, onClose, children }: { title: ReactNode; sub?: ReactNode; onClose: () => void; children: ReactNode }) {
  useEffect(() => {
    const k = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', k);
    document.body.style.overflow = 'hidden';
    return () => { window.removeEventListener('keydown', k); document.body.style.overflow = ''; };
  }, [onClose]);
  return (
    <div className="dveil" onMouseDown={onClose}>
      <aside className="drawer" onMouseDown={(e) => e.stopPropagation()} role="dialog" aria-modal="true">
        <div className="drawer__head">
          <div><h3>{title}</h3>{sub && <p>{sub}</p>}</div>
          <button className="icon-btn" aria-label="Close" onClick={onClose}><Icon n="x" /></button>
        </div>
        <div className="drawer__body">{children}</div>
      </aside>
    </div>
  );
}

/** Ask for a reason, then run the change. */
export function ReasonModal({ title, text, confirm, onClose, run }: { title: string; text: string; confirm: string; onClose: () => void; run: (reason: string) => Promise<void> }) {
  const [reason, setReason] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);
  return (
    <Modal title={title} sub={text} onClose={onClose}>
      <form onSubmit={async (e) => {
        e.preventDefault(); setBusy(true);
        try { await run(reason); onClose(); } catch (x) { setErr((x as Error).message); } finally { setBusy(false); }
      }}>
        {err && <div className="err">{err}</div>}
        <Field label="Reason (saved in the activity log)">
          <textarea className="input" rows={3} value={reason} onChange={(e) => setReason(e.target.value)} required autoFocus placeholder="e.g. Lawyer cleared this for internal training" />
        </Field>
        <div className="row row--end">
          <button type="button" className="btn" onClick={onClose}>Cancel</button>
          <button className="btn btn--deep" disabled={busy || !reason.trim()}>{busy ? 'Saving…' : confirm}</button>
        </div>
      </form>
    </Modal>
  );
}

export const Field = ({ label, hint, children }: { label: string; hint?: ReactNode; children: ReactNode }) => (
  <label className="field"><span className="label">{label}</span>{children}{hint && <span className="hint">{hint}</span>}</label>
);

export function Slider({ value, min, max, step, onChange, fmt }: { value: number; min: number; max: number; step: number; onChange: (v: number) => void; fmt?: (v: number) => string }) {
  return (
    <div className="slider">
      <input type="range" min={min} max={max} step={step} value={value} onChange={(e) => onChange(Number(e.target.value))} />
      <output>{fmt ? fmt(value) : value}</output>
    </div>
  );
}

/** Pick several languages from a long list, with search. */
export function LangPicker({ all, value, onChange, placeholder = 'Search languages…' }: { all: { code: string; name: string }[]; value: string[]; onChange: (v: string[]) => void; placeholder?: string }) {
  const [q, setQ] = useState('');
  const s = q.trim().toLowerCase();
  const hits = s ? all.filter((l) => !value.includes(l.code) && `${l.name} ${l.code}`.toLowerCase().includes(s)).slice(0, 8) : [];
  const name = (c: string) => all.find((l) => l.code === c)?.name || c;
  return (
    <div className="lp">
      <div className="chips">
        {value.map((c) => (
          <span key={c} className="chip on">{name(c)} <button type="button" aria-label={`Remove ${name(c)}`} onClick={() => onChange(value.filter((x) => x !== c))}>×</button></span>
        ))}
      </div>
      <input className="input" value={q} onChange={(e) => setQ(e.target.value)} placeholder={placeholder} />
      {hits.length > 0 && (
        <div className="lp__menu">
          {hits.map((l) => (
            <button type="button" key={l.code} onClick={() => { onChange([...value, l.code]); setQ(''); }}>{l.name} <span className="mono">{l.code}</span></button>
          ))}
        </div>
      )}
    </div>
  );
}

/* ---------- toast ---------- */
const ToastCtx = createContext<(msg: string, tone?: 'ok' | 'err') => void>(() => {});
export function ToastHost({ children }: { children: ReactNode }) {
  const [t, setT] = useState<{ msg: string; tone: 'ok' | 'err'; id: number } | null>(null);
  const show = (msg: string, tone: 'ok' | 'err' = 'ok') => {
    const id = Date.now();
    setT({ msg, tone, id });
    setTimeout(() => setT((c) => (c?.id === id ? null : c)), 3200);
  };
  return (
    <ToastCtx.Provider value={show}>
      {children}
      {t && <div className={`toast toast--${t.tone}`} role="status">{t.msg}</div>}
    </ToastCtx.Provider>
  );
}
export const useToast = () => useContext(ToastCtx);

export function CopyBox({ text, label = 'Copy' }: { text: string; label?: string }) {
  const [done, setDone] = useState(false);
  return (
    <div className="secret mono">
      <span style={{ flex: 1 }}>{text}</span>
      <button type="button" className="btn btn--sm" onClick={() => { navigator.clipboard.writeText(text); setDone(true); }}>{done ? 'Copied' : label}</button>
    </div>
  );
}

export const pct = (v: number | null | undefined, d = 1) => (v === null || v === undefined ? '—' : `${(v * 100).toFixed(d)}%`);
