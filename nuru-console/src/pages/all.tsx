import React, { useEffect, useMemo, useState } from 'react';
import { api, ago, blobUrl, fileToB64 } from '../api';
import { Err, Exp, I, Player, Recorder, Spin, useToast } from '../ui';
import { Orb } from '../NuruOrb';
import type { User } from '../App';

type PageProps = { user: User; go: (p: string) => void; setUser: (u: User) => void };
type Cat = { languages: any[]; voices: any[]; clones: any[]; scopes: string[]; delivery: string[] };

function useCatalog() {
  const [c, setC] = useState<Cat | null>(null);
  const load = () => api('tools?action=catalog').then(setC).catch(() => undefined);
  useEffect(() => { void load(); }, []);
  return [c, load] as const;
}
const toolName: Record<string, string> = { tts: 'Speech', asr: 'Transcript', translate: 'Translation', clone: 'Clone' };
const Head = ({ t, d }: { t: string; d: string }) => <div className="page-h"><h1>{t}</h1><p>{d}</p></div>;

function LangPicker({ langs, value, onChange, filter }: { langs: any[]; value: string; onChange: (c: string) => void; filter?: (l: any) => boolean }) {
  const list = filter ? langs.filter(filter) : langs;
  return <div className="lang-grid">{list.map((l) => (
    <button key={l.code} className={'lang' + (value === l.code ? ' on' : '')} onClick={() => onChange(l.code)}>
      <b>{l.name} {l.experimental && <Exp />}</b><span>{l.native} · {l.region}</span></button>))}</div>;
}

export function Overview({ user, go }: PageProps) {
  const [d, setD] = useState<any>(null);
  useEffect(() => { api('data?action=overview').then(setD).catch(() => undefined); }, []);
  const first = (user.name || '').split(' ')[0];
  const tools: [string, string, string, string, keyof typeof I][] = [
    ['studio', 'Voice Studio', 'Text to speech in 16 languages.', 't-blue', 'mic'], ['transcribe', 'Transcribe', 'Convert audio to text.', 't-peach', 'text'],
    ['translate', 'Translate speech', 'Translate spoken audio between languages.', 't-pink', 'swap'], ['clone', 'Clone a voice', 'Create a voice from a short sample.', 't-mint', 'user'],
    ['keys', 'API keys', 'Create and manage API keys.', 't-lilac', 'key'], ['monitoring', 'Monitoring', 'Requests, latency and success rate.', 't-sun', 'chart'],
  ];
  return <>
    <div className="hero"><div><h1>{first ? first + ', welcome' : 'Welcome'}</h1><p>Text to speech, transcription, speech translation and voice cloning for African languages.</p>
      <div className="row" style={{ marginTop: 18 }}><button className="btn" style={{ background: '#fff', color: '#14142b' }} onClick={() => go('studio')}>Open Voice Studio</button></div></div><Orb className="orb-c hero-orb" /></div>
    <div className="stats" style={{ marginBottom: 18 }}>
      {[['Speech made', d?.totals.tts], ['Transcripts', d?.totals.asr], ['Translations', d?.totals.translate], ['Cloned voices', d?.totals.voices]].map(([l, v]) => <div className="stat" key={l as string}><b>{v ?? '–'}</b><span>{l}</span></div>)}</div>
    <div className="grid g3">{tools.map(([id, t, s, cls, ic]) => <button key={id} className={'tool ' + cls} onClick={() => go(id)}><span className="ico">{I[ic]}</span><h3>{t}</h3><p>{s}</p><span className="go">Open →</span></button>)}</div>
    {d?.recent?.length > 0 && <div className="card" style={{ marginTop: 18 }}><h3>Recent</h3><table className="table"><tbody>{d.recent.map((r: any) => <tr key={r.id}><td>{toolName[r.tool] ?? r.tool}</td><td>{r.language}</td><td>{r.provider} {r.experimental && <Exp />}</td><td className="sub">{ago(r.created_at)}</td></tr>)}</tbody></table></div>}
  </>;
}

export function Studio(_: PageProps) {
  const [c, reload] = useCatalog(); const toast = useToast();
  const [lang, setLang] = useState('yor'); const [text, setText] = useState(''); const [voice, setVoice] = useState(''); const [delivery, setDelivery] = useState('natural');
  const [busy, setBusy] = useState(false); const [err, setErr] = useState(''); const [out, setOut] = useState<{ url: string; engine: string; exp: boolean; ms: number } | null>(null);
  void reload;
  const awarri = c?.languages.find((l) => l.code === lang)?.experimental;
  const voices = useMemo(() => [...(c?.voices ?? []).filter((v) => v.for.includes('*') || v.for.includes(lang)), ...(c?.clones ?? []).map((x) => ({ id: x.provider_voice_id, name: x.name + ' (yours)', style: 'Cloned voice' }))], [c, lang]);
  async function run() {
    setBusy(true); setErr(''); setOut(null);
    try { const r = await api('tools?action=speak', { language: lang, text, voice: awarri ? undefined : voice || undefined, delivery }); setOut({ url: blobUrl(r.audio, r.mime), engine: r.engine, exp: r.experimental, ms: r.ms }); }
    catch (e: any) { setErr(e.message); toast('Could not generate'); } finally { setBusy(false); }
  }
  return <>
    <Head t="Voice Studio" d="Convert text to speech. Choose a language, a voice and a delivery style." />
    <div className="grid" style={{ gridTemplateColumns: '1.5fr 1fr', alignItems: 'start' }}>
      <div className="card"><h3>Language</h3><div style={{ margin: '10px 0 20px' }}>{c ? <LangPicker langs={c.languages} value={lang} onChange={setLang} filter={(l) => l.tts} /> : <Spin dark />}</div>
        <div className="field"><label htmlFor="tx">Your text</label><textarea id="tx" className="in" maxLength={1500} value={text} onChange={(e) => setText(e.target.value)} placeholder="Enter text" /><span className="sub">{text.length}/1500</span></div>
        <Err msg={err} />
        <button className="btn" disabled={busy || text.trim().length < 2} onClick={run}>{busy ? <><Spin /> Generating…</> : 'Generate speech'}</button>
        {out && <div style={{ marginTop: 18 }}><Player src={out.url} label={`${out.engine} · ${(out.ms / 1000).toFixed(1)}s`} />{out.exp && <p className="note" style={{ marginTop: 12 }}>This language is <b>experimental</b>. Output has not been reviewed by native speakers yet.</p>}</div>}
      </div>
      <div className="card"><h3>Voice</h3>
        {awarri ? <p className="sub" style={{ margin: '8px 0' }}>This language uses a fixed voice.</p> : <div className="field" style={{ marginTop: 10 }}>
          <select className="in" value={voice} onChange={(e) => setVoice(e.target.value)} aria-label="Voice"><option value="">Recommended for this language</option>{voices.map((v) => <option key={v.id} value={v.id}>{v.name} · {v.style}</option>)}</select></div>}
        <h3 style={{ marginTop: 18 }}>Delivery</h3>
        <div className="chips" style={{ marginTop: 10 }}>{[['natural', 'Natural'], ['excited', 'Excited'], ['whisper', 'Whisper'], ['warm_laugh', 'Warm laugh']].map(([id, l]) => <button key={id} disabled={!!awarri} className={'chip' + (delivery === id ? ' on' : '')} onClick={() => setDelivery(id)}>{l}</button>)}</div>
        <p className="sub" style={{ marginTop: 14 }}>Delivery style is available for languages that use the main engine.</p></div>
    </div></>;
}

function AudioInput({ onAudio, file }: { onAudio: (b: Blob, n: string) => void; file: string }) {
  return <div className="row"><label className="btn line" style={{ cursor: 'pointer' }}>Upload audio<input type="file" accept="audio/*,video/*" hidden onChange={(e) => { const f = e.target.files?.[0]; if (f) onAudio(f, f.name); }} /></label><Recorder onBlob={onAudio} />{file && <span className="sub">{file}</span>}</div>;
}
async function ready(blob: Blob) { if (blob.size > 2_900_000) throw new Error('That audio is too large. Keep it under 3 MB (about 2 minutes).'); return fileToB64(blob); }

export function Transcribe(_: PageProps) {
  const [c] = useCatalog(); const [lang, setLang] = useState('yor'); const [blob, setBlob] = useState<Blob | null>(null); const [name, setName] = useState('');
  const [busy, setBusy] = useState(false); const [err, setErr] = useState(''); const [res, setRes] = useState<any>(null); const toast = useToast();
  async function run() { setBusy(true); setErr(''); setRes(null); try { setRes(await api('tools?action=transcribe', { language: lang, audio: await ready(blob!), filename: name })); } catch (e: any) { setErr(e.message); } finally { setBusy(false); } }
  return <><Head t="Transcribe" d="Convert audio to text. Supports common audio formats up to 3 MB." />
    <div className="card"><h3>Language spoken</h3><div style={{ margin: '10px 0 20px' }}>{c ? <LangPicker langs={c.languages} value={lang} onChange={setLang} filter={(l) => l.asr} /> : <Spin dark />}</div>
      <AudioInput file={name} onAudio={(b, n) => { setBlob(b); setName(n); setRes(null); }} /><div style={{ height: 16 }} /><Err msg={err} />
      <button className="btn" disabled={busy || !blob} onClick={run}>{busy ? <><Spin /> Listening…</> : 'Transcribe'}</button>
      {res && <div style={{ marginTop: 18 }}><div className="field"><label>Transcript {res.experimental && <Exp />}</label><textarea className="in" readOnly value={res.text} /></div><button className="btn ghost sm" onClick={() => { void navigator.clipboard.writeText(res.text); toast('Copied'); }}>Copy text</button></div>}</div></>;
}

export function Translate(_: PageProps) {
  const [c] = useCatalog(); const [s, setS] = useState('yor'); const [t, setT] = useState('eng'); const [blob, setBlob] = useState<Blob | null>(null); const [name, setName] = useState('');
  const [busy, setBusy] = useState(false); const [err, setErr] = useState(''); const [res, setRes] = useState<any>(null);
  const ok = (l: any) => l.translate;
  async function run() { setBusy(true); setErr(''); setRes(null); try { const r = await api('tools?action=translate', { source: s, target: t, audio: await ready(blob!) }); setRes({ ...r, url: r.audio ? blobUrl(r.audio, r.mime) : null }); } catch (e: any) { setErr(e.message); } finally { setBusy(false); } }
  return <><Head t="Translate speech" d="Translate spoken audio. Supported: Yoruba, Hausa, Igbo, Nigerian Pidgin and English." />
    <div className="card"><div className="grid g2"><div><h3>From</h3><div style={{ margin: '10px 0' }}>{c && <LangPicker langs={c.languages} value={s} onChange={setS} filter={ok} />}</div></div><div><h3>To</h3><div style={{ margin: '10px 0' }}>{c && <LangPicker langs={c.languages} value={t} onChange={setT} filter={ok} />}</div></div></div>
      <AudioInput file={name} onAudio={(b, n) => { setBlob(b); setName(n); setRes(null); }} /><div style={{ height: 16 }} /><Err msg={err} />
      <button className="btn" disabled={busy || !blob} onClick={run}>{busy ? <><Spin /> Translating…</> : 'Translate'}</button>
      {res && <div style={{ marginTop: 18 }} className="grid g2"><div className="field"><label>Heard</label><textarea className="in" style={{ minHeight: 90 }} readOnly value={res.source} /></div><div className="field"><label>Translated {res.experimental && <Exp />}</label><textarea className="in" style={{ minHeight: 90 }} readOnly value={res.translated} /></div>{res.url && <div style={{ gridColumn: '1/-1' }}><Player src={res.url} /></div>}</div>}</div></>;
}

export function Clone(_: PageProps) {
  const [c, reload] = useCatalog(); const toast = useToast();
  const [name, setName] = useState(''); const [blob, setBlob] = useState<Blob | null>(null); const [fn, setFn] = useState(''); const [ok, setOk] = useState(false); const [busy, setBusy] = useState(false); const [err, setErr] = useState('');
  async function run() { setBusy(true); setErr(''); try { await api('tools?action=clone', { name, audio: await ready(blob!), consent: true }); toast('Voice created'); setName(''); setBlob(null); setFn(''); setOk(false); await reload(); } catch (e: any) { setErr(e.message); } finally { setBusy(false); } }
  return <><Head t="Clone a voice" d="Create a voice from a clear reference recording. Up to 5 voices per account." />
    <div className="grid g2" style={{ alignItems: 'start' }}><div className="card"><div className="field"><label htmlFor="vn">Voice name</label><input id="vn" className="in" maxLength={40} value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g. My narrator voice" /></div>
      <AudioInput file={fn} onAudio={(b, n) => { setBlob(b); setFn(n); }} /><div style={{ height: 16 }} />
      <label className="row" style={{ alignItems: 'flex-start', marginBottom: 16, flexWrap: 'nowrap' }}><input type="checkbox" checked={ok} onChange={(e) => setOk(e.target.checked)} style={{ marginTop: 4 }} /><span style={{ fontSize: 14 }}>This is my own voice, or the owner gave me clear permission to clone it. I will not use it to deceive anyone.</span></label>
      <Err msg={err} /><button className="btn" disabled={busy || !blob || !ok || name.trim().length < 2} onClick={run}>{busy ? <><Spin /> Creating…</> : 'Create voice'}</button></div>
      <div className="card"><h3>Your voices</h3>{c?.clones.length ? <table className="table"><tbody>{c.clones.map((v: any) => <tr key={v.id}><td><b>{v.name}</b><div className="sub">{ago(v.created_at)}</div></td><td style={{ textAlign: 'right' }}><button className="btn danger sm" onClick={async () => { await api('tools?action=clone_delete', { id: v.id }); await reload(); }}>Delete</button></td></tr>)}</tbody></table> : <div className="empty"><b>No voices yet</b>Your cloned voices will show here and in Voice Studio.</div>}</div></div></>;
}

export function History(_: PageProps) {
  const [items, setItems] = useState<any[] | null>(null); const [aud, setAud] = useState<Record<string, string>>({});
  const load = () => api('data?action=history').then((r) => setItems(r.items)).catch(() => setItems([]));
  useEffect(() => { void load(); }, []);
  async function fetchAudio(id: string) { const r = await api('data?action=audio&id=' + id); setAud((a) => ({ ...a, [id]: blobUrl(r.audio, r.mime) })); }
  return <><Head t="History" d="Your 40 most recent results. Stored encrypted and visible only to you." />
    <div className="card">{items === null ? <Spin dark /> : !items.length ? <div className="empty"><b>Nothing here yet</b>Results you create will appear here.</div> :
      <table className="table"><thead><tr><th>Type</th><th>Language</th><th>Text</th><th /></tr></thead><tbody>{items.map((r) => <tr key={r.id}>
        <td><b>{toolName[r.tool] ?? r.tool}</b><div className="sub">{ago(r.created_at)}</div></td><td>{r.language} {r.experimental && <Exp />}</td>
        <td style={{ maxWidth: 420 }}>{r.input}{r.output && <div className="sub" style={{ marginTop: 4 }}>{r.output}</div>}{aud[r.id] && <div style={{ marginTop: 8 }}><Player src={aud[r.id]!} /></div>}</td>
        <td style={{ whiteSpace: 'nowrap', textAlign: 'right' }}>{r.has_audio && !aud[r.id] && <button className="btn ghost sm" onClick={() => fetchAudio(r.id)}>Play</button>} <button className="btn danger sm" onClick={async () => { await api('data?action=history_delete', { id: r.id }); await load(); }}>Delete</button></td></tr>)}</tbody></table>}</div></>;
}

export function Keys(_: PageProps) {
  const [keys, setKeys] = useState<any[] | null>(null); const [name, setName] = useState(''); const [scopes, setScopes] = useState<string[]>(['tts']); const [secret, setSecret] = useState(''); const [err, setErr] = useState(''); const toast = useToast();
  const load = () => api('data?action=keys').then((r) => setKeys(r.keys)).catch(() => setKeys([]));
  useEffect(() => { void load(); }, []);
  async function create() { setErr(''); try { const r = await api('data?action=key_create', { name, scopes }); setSecret(r.secret); setName(''); await load(); } catch (e: any) { setErr(e.message); } }
  return <><Head t="API keys" d="Manage keys for the Nuru API. The API is not available to the public yet. Each key is shown once, at creation." />
    <div className="grid g2" style={{ alignItems: 'start' }}><div className="card"><h3>Create a key</h3><div className="field" style={{ marginTop: 12 }}><label htmlFor="kn">Name</label><input id="kn" className="in" maxLength={60} value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g. My mobile app" /></div>
      <div className="chips" style={{ marginBottom: 16 }}>{[['tts', 'Speech'], ['asr', 'Transcribe']].map(([id, l]) => <button key={id} className={'chip' + (scopes.includes(id) ? ' on' : '')} onClick={() => setScopes(scopes.includes(id) ? scopes.filter((s) => s !== id) : [...scopes, id])}>{l}</button>)}</div>
      <Err msg={err} /><button className="btn" disabled={name.trim().length < 2 || !scopes.length} onClick={create}>Create key</button>
      {secret && <div style={{ marginTop: 16 }}><div className="note"><b>Copy this key now.</b> You will not see it again.</div><div className="code" style={{ marginTop: 10 }}>{secret}</div><button className="btn ghost sm" style={{ marginTop: 10 }} onClick={() => { void navigator.clipboard.writeText(secret); toast('Copied'); }}>Copy key</button></div>}</div>
      <div className="card"><h3>Your keys</h3>{keys === null ? <Spin dark /> : !keys.length ? <div className="empty"><b>No keys yet</b>Create one to get started.</div> : <table className="table"><tbody>{keys.map((k) => <tr key={k.id}><td><b>{k.name}</b><div className="sub">{k.prefix}… · {k.scopes.join(', ')} · {k.last_used_at ? 'used ' + ago(k.last_used_at) : 'never used'}</div></td>
        <td style={{ textAlign: 'right', whiteSpace: 'nowrap' }}>{k.revoked_at ? <span className="badge b-off">Revoked</span> : <><button className="btn ghost sm" onClick={async () => { await api('data?action=key_toggle', { id: k.id, enabled: !k.enabled }); await load(); }}>{k.enabled ? 'Pause' : 'Resume'}</button> <button className="btn danger sm" onClick={async () => { await api('data?action=key_revoke', { id: k.id }); await load(); }}>Revoke</button></>}</td></tr>)}</tbody></table>}</div></div>
    <div className="card" style={{ marginTop: 16 }}><h3>Quickstart</h3>
      <h4 className="dh">Base URL</h4><div className="code">https://nuru-console.vercel.app/api/v1</div>
      <h4 className="dh">Authentication</h4><p className="sub">Send your key in the <code>x-api-key</code> header. Keep keys on your server, never in browser or mobile code. Each key works only for the scopes it was created with.</p><div className="code">x-api-key: nrk_YOUR_KEY</div>
      <h4 className="dh">Limits</h4><table className="table"><thead><tr><th>Scope</th><th>Endpoint</th><th>Requests / min</th></tr></thead><tbody><tr><td>tts</td><td>POST /speak</td><td>30</td></tr><tr><td>asr</td><td>POST /transcribe</td><td>30</td></tr><tr><td>-</td><td>GET /languages</td><td>30</td></tr></tbody></table>
      <h4 className="dh">Errors</h4><table className="table"><tbody>{[['401','invalid_api_key','The key is missing, wrong or revoked.'],['403','scope_missing','The key is not allowed to use this service.'],['400','bad_request','The input is invalid or too large.'],['429','rate_limited','Too many requests. Retry shortly.'],['503','provider_unavailable','The voice engine is busy or unavailable.']].map(([c,k,d])=><tr key={k}><td><code>{c}</code></td><td><code>{k}</code></td><td>{d}</td></tr>)}</tbody></table>
      <h4 className="dh">Create speech</h4><p className="sub"><span className="badge b-ok">POST</span> /api/v1?path=speak</p><div className="code">{`curl -X POST "https://nuru-console.vercel.app/api/v1?path=speak" \\
  -H "x-api-key: YOUR_KEY" \\
  -H "content-type: application/json" \\
  -d '{"language":"yor","text":"Ẹ káàbọ̀"}'`}</div>
      <p className="sub" style={{ marginTop: 10 }}>Response</p><div className="code">{`{ "mime": "audio/mpeg", "audio": "<base64>", "experimental": false }`}</div>
      <h4 className="dh">Transcribe audio</h4><p className="sub"><span className="badge b-ok">POST</span> /api/v1?path=transcribe</p><div className="code">{`{ "language": "yor", "audio": "<base64, up to 3 MB>" }`}</div>
      <p className="sub" style={{ marginTop: 10 }}>Response</p><div className="code">{`{ "text": "...", "experimental": false }`}</div></div>
    </>;
}

export function Monitoring(_: PageProps) {
  const [d, setD] = useState<any>(null);
  useEffect(() => { api('data?action=monitoring').then(setD).catch(() => undefined); }, []);
  if (!d) return <Spin dark />;
  const max = Math.max(1, ...d.days.map((x: any) => x.calls)); const rate = d.summary.calls ? Math.round((d.summary.ok / d.summary.calls) * 100) : 100;
  return <><Head t="Monitoring" d="Usage, latency and success rate for the last 30 days." />
    <div className="stats" style={{ marginBottom: 16 }}>{[['Requests', d.summary.calls], ['Success rate', rate + '%'], ['Median speed', (d.summary.p50 / 1000).toFixed(1) + 's'], ['Slowest 5%', (d.summary.p95 / 1000).toFixed(1) + 's']].map(([l, v]) => <div className="stat" key={l as string}><b>{v}</b><span>{l}</span></div>)}</div>
    <div className="card"><h3>Requests, last 14 days</h3><div className="bars">{d.days.map((x: any) => <div key={x.day} data-t={`${x.day}: ${x.calls}`} style={{ height: (x.calls / max) * 100 + '%' }} />)}</div><div className="axis">{d.days.map((x: any) => <span key={x.day}>{x.day.slice(8)}</span>)}</div></div>
    <div className="grid g2" style={{ marginTop: 16 }}><div className="card"><h3>By language</h3>{d.langs.length ? <table className="table"><tbody>{d.langs.map((l: any) => <tr key={l.language}><td>{l.language}</td><td style={{ textAlign: 'right' }}>{l.calls}</td></tr>)}</tbody></table> : <div className="empty">No data yet</div>}</div>
      <div className="card"><h3>By tool</h3>{d.tools.length ? <table className="table"><tbody>{d.tools.map((l: any) => <tr key={l.tool}><td>{toolName[l.tool] ?? l.tool}</td><td style={{ textAlign: 'right' }}>{l.calls}</td></tr>)}</tbody></table> : <div className="empty">No data yet</div>}</div></div></>;
}

export function Billing(_: PageProps) {
  return <><Head t="Billing" d="Plans and pricing." /><div className="card"><div className="empty"><b>No charges during early access</b>Pricing will be published before general availability.</div></div></>;
}

export function Help(_: PageProps) {
  const [kind, setKind] = useState('idea'); const [msg, setMsg] = useState(''); const [done, setDone] = useState(false); const [err, setErr] = useState('');
  async function send() { setErr(''); try { await api('data?action=feedback', { kind, message: msg }); setDone(true); setMsg(''); } catch (e: any) { setErr(e.message); } }
  return <><Head t="Help and feedback" d="Report a problem, suggest a feature or request a language." />
    <div className="grid g2" style={{ alignItems: 'start' }}><div className="card"><div className="chips" style={{ marginBottom: 16 }}>{[['idea', 'Idea'], ['problem', 'Problem'], ['language', 'Language request'], ['other', 'Other']].map(([id, l]) => <button key={id} className={'chip' + (kind === id ? ' on' : '')} onClick={() => setKind(id)}>{l}</button>)}</div>
      <div className="field"><textarea className="in" maxLength={2000} value={msg} onChange={(e) => { setMsg(e.target.value); setDone(false); }} aria-label="Message" placeholder="Describe your request" /></div><Err msg={err} />{done && <div className="note" style={{ marginBottom: 12 }}>Message received.</div>}<button className="btn" disabled={msg.trim().length < 3} onClick={send}>Send</button></div>
      <div className="card"><h3>Notes</h3><ul style={{ color: '#4b4b6b', lineHeight: 1.8, paddingLeft: 18 }}><li>Igbo and Nigerian Pidgin are experimental.</li><li>Clone only voices you own or have written permission to use.</li><li>Results are encrypted at rest.</li><li>The Nuru API is not available to the public yet.</li></ul></div></div></>;
}
