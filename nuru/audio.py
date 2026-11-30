"""Audio loading, measurement and cleaning. Pure numpy/librosa so it runs anywhere."""
from __future__ import annotations

import io
from dataclasses import dataclass, asdict

import librosa
import numpy as np
import soundfile as sf

try:  # optional, better loudness
    import pyloudnorm as pyln
except Exception:  # pragma: no cover
    pyln = None


def decode(data: bytes | str) -> tuple[np.ndarray, int]:
    """Decode wav/flac/ogg/mp3 bytes or a path to mono float32."""
    src = io.BytesIO(data) if isinstance(data, (bytes, bytearray)) else data
    try:
        x, sr = sf.read(src, dtype="float32", always_2d=False)
    except Exception:
        if isinstance(src, io.BytesIO):
            src.seek(0)
        x, sr = librosa.load(src, sr=None, mono=True)
    if x.ndim > 1:
        x = x.mean(axis=1)
    return x.astype(np.float32), int(sr)


@dataclass
class Metrics:
    duration: float
    peak: float
    rms_db: float
    clip_ratio: float
    snr_db: float
    bandwidth_hz: float
    lead_sil: float
    trail_sil: float
    dc: float
    f0_median: float

    def dict(self):
        return {k: (round(v, 4) if isinstance(v, float) else v) for k, v in asdict(self).items()}


def _frames_db(x: np.ndarray, sr: int, frame=0.025, hop=0.010) -> np.ndarray:
    n, h = int(frame * sr), int(hop * sr)
    if len(x) < n:
        return np.array([-120.0])
    fr = librosa.util.frame(x, frame_length=n, hop_length=h)
    return 10 * np.log10(np.mean(fr**2, axis=0) + 1e-12)


def estimate_snr(x: np.ndarray, sr: int) -> float:
    """Energy-percentile SNR: loud frames (speech) vs quiet frames (floor)."""
    db = _frames_db(x, sr)
    if len(db) < 10:
        return 0.0
    speech = np.percentile(db, 90)
    floor = np.percentile(db, 5)
    return float(speech - floor)


def bandwidth(x: np.ndarray, sr: int, rel_db: float = 50.0) -> float:
    """Highest frequency where the long-term speech spectrum is within `rel_db` of its peak.

    Full-band studio audio reaches 14-20 kHz; telephone or upsampled 8 kHz audio stops near 4 kHz.
    """
    S = np.abs(librosa.stft(x, n_fft=2048, hop_length=512)) ** 2
    if S.size == 0:
        return 0.0
    frame_e = S.sum(axis=0)
    keep = frame_e > np.percentile(frame_e, 50)
    ltas = 10 * np.log10((S[:, keep] if keep.any() else S).mean(axis=1) + 1e-20)
    above = np.where(ltas > ltas.max() - rel_db)[0]
    return float(above.max() * sr / 2048) if len(above) else 0.0


def silences(x: np.ndarray, sr: int, top_db: float) -> tuple[float, float]:
    _, (a, b) = librosa.effects.trim(x, top_db=top_db)
    return a / sr, (len(x) - b) / sr


def f0_median(x: np.ndarray, sr: int) -> float:
    try:
        y = librosa.resample(x, orig_sr=sr, target_sr=16000) if sr != 16000 else x
        f0 = librosa.yin(y, fmin=60, fmax=400, sr=16000, frame_length=1024)
        f0 = f0[(f0 > 60) & (f0 < 400)]
        return float(np.median(f0)) if len(f0) else 0.0
    except Exception:
        return 0.0


def measure(x: np.ndarray, sr: int, top_db: float = 40, with_f0: bool = True) -> Metrics:
    peak = float(np.max(np.abs(x))) if len(x) else 0.0
    rms = float(np.sqrt(np.mean(x**2))) if len(x) else 0.0
    lead, trail = silences(x, sr, top_db) if len(x) else (0.0, 0.0)
    return Metrics(
        duration=len(x) / sr,
        peak=peak,
        rms_db=20 * np.log10(rms + 1e-9),
        clip_ratio=float(np.mean(np.abs(x) >= 0.999)) if len(x) else 0.0,
        snr_db=estimate_snr(x, sr),
        bandwidth_hz=bandwidth(x, sr),
        lead_sil=lead,
        trail_sil=trail,
        dc=float(np.mean(x)) if len(x) else 0.0,
        f0_median=f0_median(x, sr) if with_f0 else 0.0,
    )


def clean(x: np.ndarray, sr: int, target_sr: int, top_db: float, pad_sec: float, lufs: float) -> np.ndarray:
    """DC removal, trim, pad, resample, loudness normalise, safety-limit."""
    x = x - np.mean(x)
    y, _ = librosa.effects.trim(x, top_db=top_db)
    if sr != target_sr:
        y = librosa.resample(y, orig_sr=sr, target_sr=target_sr, res_type="soxr_hq")
    pad = np.zeros(int(pad_sec * target_sr), dtype=np.float32)
    y = np.concatenate([pad, y.astype(np.float32), pad])
    if pyln is not None and len(y) > target_sr * 0.5:
        meter = pyln.Meter(target_sr)
        loud = meter.integrated_loudness(y)
        if np.isfinite(loud):
            y = pyln.normalize.loudness(y, loud, lufs)
    else:  # RMS fallback (approx. -23 LUFS ≈ -23 dBFS RMS for speech)
        rms = np.sqrt(np.mean(y**2)) + 1e-9
        y = y * (10 ** (lufs / 20) / rms)
    peak = np.max(np.abs(y)) + 1e-9
    if peak > 0.97:
        y = y * (0.97 / peak)
    return y.astype(np.float32)


def write_wav(path, y: np.ndarray, sr: int) -> None:
    sf.write(path, y, sr, subtype="PCM_16")
