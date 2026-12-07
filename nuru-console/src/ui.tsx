import React, { createContext, useContext, useEffect, useRef, useState } from 'react';

const P = (d: string) => (
  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"><path d={d} /></svg>
);
export const I = {
  home: P('M3 11l9-8 9 8M5 10v10h5v-6h4v6h5V10'),
  mic: P('M12 3a3 3 0 0 0-3 3v6a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM5 11a7 7 0 0 0 14 0M12 18v3'),
  wave: P('M3 12h2M7 8v8M11 4v16M15 8v8M19 10v4M21 12h0'),
  text: P('M4 6h16M4 12h16M4 18h10'),
  swap: P('M7 7h12l-3-3M17 17H5l3 3'),
  user: P('M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21a8 8 0 0 1 16 0'),
  clock: P('M12 7v5l3 2M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0z'),
  key: P('M15 7a4 4 0 1 1-3.5 6L4 20v-3h3v-3h3l1.5-1.5A4 4 0 0 1 15 7z'),
  chart: P('M4 20V10M10 20V4M16 20v-7M22 20H2'),
  card: P('M3 7h18v10H3zM3 11h18'),
  help: P('M12 17h0M9.5 9a2.5 2.5 0 1 1 3.5 2.3c-.7.4-1 1-1 1.7M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0z'),
  play: <svg viewBox="0 0 24 24" fill="currentColor"><path d="M8 5v14l11-7z" /></svg>,
  pause: <svg viewBox="0 0 24 24" fill="currentColor"><path d="M7 5h4v14H7zM13 5h4v14h-4z" /></svg>,
};

type Toast = { id: number; text: string };
const ToastCtx = createContext<(t: string) => void>(() => undefined);
export const useToast = () => useContext(ToastCtx);
export function ToastHost({ children }: { children: React.ReactNode }) {
  const [t, setT] = useState<Toast | null>(null);
  const show = (text: string) => { const id = Date.now(); setT({ id, text }); setTimeout(() => setT((c) => (c?.id === id ? null : c)), 3600); };
  return <ToastCtx.Provider value={show}>{children}{t && <div className="toast" role="status">{t.text}</div>}</ToastCtx.Provider>;
}

export function Spin({ dark }: { dark?: boolean }) { return <span className={'spin' + (dark ? ' dark' : '')} aria-label="Loading" />; }
export const Err = ({ msg }: { msg: string }) => (msg ? <div className="err" role="alert">{msg}</div> : null);
export const Exp = () => <span className="badge b-exp">Experimental</span>;

export function Player({ src, label }: { src: string; label?: string }) {
  const a = useRef<HTMLAudioElement>(null);
  const [on, setOn] = useState(false), [p, setP] = useState(0);
  useEffect(() => { setOn(false); setP(0); }, [src]);
  return (
    <div className="player">
      <audio ref={a} src={src} onEnded={() => setOn(false)} onTimeUpdate={() => a.current && setP((a.current.currentTime / (a.current.duration || 1)) * 100)} />
      <button className="play" aria-label={on ? 'Pause' : 'Play'} onClick={() => { if (!a.current) return; if (on) a.current.pause(); else void a.current.play(); setOn(!on); }}>{on ? I.pause : I.play}</button>
      <div className="bar"><i style={{ width: p + '%' }} /></div>
      {label && <span className="sub">{label}</span>}
      <a className="btn sm line" href={src} download="nuru-audio">Download</a>
    </div>
  );
}

// Record from the microphone, return a WAV-ish blob (browser decides the container).
export function Recorder({ onBlob }: { onBlob: (b: Blob, name: string) => void }) {
  const [rec, setRec] = useState(false); const mr = useRef<MediaRecorder | null>(null); const chunks = useRef<Blob[]>([]); const [err, setErr] = useState('');
  async function toggle() {
    if (rec) { mr.current?.stop(); return; }
    try {
      const s = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true } });
      const m = new MediaRecorder(s); chunks.current = [];
      m.ondataavailable = (e) => chunks.current.push(e.data);
      m.onstop = () => { s.getTracks().forEach((t) => t.stop()); setRec(false); onBlob(new Blob(chunks.current, { type: m.mimeType }), 'recording'); };
      m.start(); mr.current = m; setRec(true); setErr('');
    } catch { setErr('Microphone access was blocked. Allow it in your browser, or upload a file instead.'); }
  }
  return <><button type="button" className={'btn ' + (rec ? 'danger' : 'line')} onClick={toggle}>{I.mic}<span style={{ marginLeft: 2 }}>{rec ? 'Stop recording' : 'Record'}</span></button>{err && <div className="sub" style={{ color: '#b3162f' }}>{err}</div>}</>;
}
