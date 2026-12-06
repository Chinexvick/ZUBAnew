import { useEffect, useRef, useState } from 'react';

/** Nuru's colours: the same seven the Nuru voice orb uses in the app. */
export const NURU_COLORS = ['#ff3b4e', '#ff8a1f', '#ff3da5', '#7a4dff', '#1fa2ff', '#19d3b0', '#ffc93c'];
const PAL = NURU_COLORS.map((h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)]);

function grad(t: number) {
  const x = (((t % 1) + 1) % 1) * PAL.length;
  const i = Math.floor(x) % PAL.length;
  const j = (i + 1) % PAL.length;
  const f = x - Math.floor(x);
  return [0, 1, 2].map((k) => Math.round(PAL[i][k] * (1 - f) + PAL[j][k] * f));
}

type Props = { level: React.MutableRefObject<number>; speaking: boolean; className?: string; label?: string };

/** The moving dot orb that shows Nuru talking. Draws on a canvas, pauses off screen, holds still for reduced motion. */
export function NuruOrb({ level, speaking, className = '', label = 'Nuru, the Zualingo voice, shown as a ring of moving coloured dots' }: Props) {
  const ref = useRef<HTMLCanvasElement>(null);
  const speakRef = useRef(speaking);
  speakRef.current = speaking;

  useEffect(() => {
    const cv = ref.current;
    if (!cv) return;
    const ctx = cv.getContext('2d');
    if (!ctx) return;
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    let raf = 0;
    let visible = true;
    let size = 0;
    let energy = 0.12;
    let t0 = performance.now();

    const fit = () => {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      size = cv.clientWidth;
      cv.width = Math.round(size * dpr);
      cv.height = Math.round(size * dpr);
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };

    const draw = (now: number) => {
      const t = (now - t0) / 1000;
      const spk = speakRef.current;
      const target = spk ? 0.35 + 0.65 * Math.min(1, level.current) : 0.12;
      energy += (target - energy) * 0.18;
      const R = size * 0.36;
      const c = size / 2;
      ctx.clearRect(0, 0, size, size);
      // soft glow behind the dots
      const gc = grad(t * 0.07);
      const gr = ctx.createRadialGradient(c, c, 0, c, c, R * 1.25);
      gr.addColorStop(0, `rgba(${gc[0]},${gc[1]},${gc[2]},${0.2 + 0.22 * energy})`);
      gr.addColorStop(1, `rgba(${gc[0]},${gc[1]},${gc[2]},0)`);
      ctx.fillStyle = gr;
      ctx.beginPath();
      ctx.arc(c, c, R * 1.25, 0, Math.PI * 2);
      ctx.fill();
      const spd = spk ? 9 : 3;
      for (let r = 0; r < 8; r++) {
        const rr = r === 0 ? 0 : r / 7.4;
        const n = r === 0 ? 1 : 6 * r;
        for (let k = 0; k < n; k++) {
          const a = (k / n) * Math.PI * 2 + (r % 2 === 0 ? t : -t) * 0.3;
          const wave = Math.sin(rr * 7 - t * spd * 0.55);
          const lift = 0.5 + 0.5 * wave;
          const dist = rr * R * (0.86 + 0.1 * energy * wave);
          const x = c + Math.cos(a) * dist;
          const y = c + Math.sin(a) * dist;
          const rad = R * (0.03 + 0.034 * energy * lift + 0.012 * (1 - rr)) * 1.15;
          const col = grad(rr * 0.55 + t * 0.06 * (spk ? 2.2 : 0.6) + (spk ? lift * 0.2 : 0));
          ctx.fillStyle = `rgba(${col[0]},${col[1]},${col[2]},${Math.min(1, Math.max(0.3, 0.45 + 0.55 * lift))})`;
          ctx.beginPath();
          ctx.arc(x, y, rad, 0, Math.PI * 2);
          ctx.fill();
        }
      }
    };

    const loop = (now: number) => {
      if (visible) draw(now);
      raf = requestAnimationFrame(loop);
    };

    fit();
    if (reduce) {
      draw(t0 + 1800);
    } else {
      raf = requestAnimationFrame(loop);
    }
    const ro = new ResizeObserver(() => {
      fit();
      if (reduce) draw(t0 + 1800);
    });
    ro.observe(cv);
    const io = new IntersectionObserver(([e]) => (visible = e.isIntersecting));
    io.observe(cv);
    return () => {
      cancelAnimationFrame(raf);
      ro.disconnect();
      io.disconnect();
    };
  }, [level]);

  return <canvas ref={ref} className={`norb ${className}`} role="img" aria-label={label} />;
}

/** Plays one of Nuru's voice samples and reports how loud it is, so the orb can move with the voice. */
export function useNuruVoice() {
  const level = useRef(0);
  const [playing, setPlaying] = useState<string | null>(null);
  const audio = useRef<HTMLAudioElement | null>(null);
  const ctx = useRef<AudioContext | null>(null);
  const analyser = useRef<AnalyserNode | null>(null);
  const raf = useRef(0);

  const stop = () => {
    audio.current?.pause();
    cancelAnimationFrame(raf.current);
    level.current = 0;
    setPlaying(null);
  };

  const play = async (id: string, url: string) => {
    if (playing === id) return stop();
    stop();
    const a = new Audio(url);
    audio.current = a;
    try {
      const AC = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      ctx.current = ctx.current ?? new AC();
      await ctx.current.resume();
      const src = ctx.current.createMediaElementSource(a);
      const an = ctx.current.createAnalyser();
      an.fftSize = 512;
      src.connect(an);
      an.connect(ctx.current.destination);
      analyser.current = an;
      const buf = new Uint8Array(an.fftSize);
      const tick = () => {
        an.getByteTimeDomainData(buf);
        let s = 0;
        for (let i = 0; i < buf.length; i++) {
          const v = (buf[i] - 128) / 128;
          s += v * v;
        }
        const rms = Math.sqrt(s / buf.length);
        level.current += (Math.min(1, rms * 4.2) - level.current) * 0.4;
        raf.current = requestAnimationFrame(tick);
      };
      tick();
    } catch {
      // No audio analysis available: the orb still moves while the voice plays.
      level.current = 0.6;
    }
    a.onended = stop;
    a.onerror = stop;
    setPlaying(id);
    try {
      await a.play();
    } catch {
      stop();
    }
  };

  useEffect(() => () => {
    audio.current?.pause();
    cancelAnimationFrame(raf.current);
    ctx.current?.close().catch(() => undefined);
  }, []);

  return { level, playing, play, stop };
}
