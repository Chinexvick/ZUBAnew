import { useEffect, useState } from 'react';
import { api } from '../api';
import { Card } from '../ui';

export default function Activity() {
  const [rows, setRows] = useState<any[]>([]);
  const [more, setMore] = useState(true);
  const [check, setCheck] = useState<any>(null);
  const [q, setQ] = useState('');
  const load = async (before?: number) => {
    const r = await api(`/api/audit${before ? `?before=${before}` : ''}`);
    setRows((x) => (before ? [...x, ...r.rows] : r.rows));
    setMore(r.rows.length === 50);
  };
  useEffect(() => { load(); }, []);
  const s = q.trim().toLowerCase();
  const shown = s ? rows.filter((r) => `${r.action} ${r.actor} ${r.target} ${JSON.stringify(r.detail)}`.toLowerCase().includes(s)) : rows;
  return (
    <Card title="Activity log" sub="Every sign-in and change by people and engines. Append-only and hash-chained: any edit or deletion is detectable."
      action={<button className="btn btn--sm" onClick={async () => setCheck(await api('/api/audit?verify=1'))}>Verify chain</button>}>
      {check && (check.ok ? <div className="ok">Chain intact · {check.checked} entries checked.</div> : <div className="err">Chain broken at entry #{check.broken_at}. Someone changed the log.</div>)}
      <input className="input" placeholder="Filter: login, switch, key, a name…" value={q} onChange={(e) => setQ(e.target.value)} />
      <div className="list" style={{ marginTop: 8 }}>
        {shown.map((r) => (
          <div className="li" key={r.id}>
            <div className="li__main">
              <div className="li__title">{r.action} {r.target && <span className="mono muted">{r.target}</span>}</div>
              <div className="li__meta">{r.actor} · {new Date(r.at).toLocaleString()}</div>
              {r.detail && Object.keys(r.detail).length > 0 && <div className="li__why mono">{JSON.stringify(r.detail)}</div>}
            </div>
            <span className="li__why mono" title={r.hash}>#{r.id} · {r.hash.slice(0, 8)}</span>
          </div>
        ))}
      </div>
      {more && rows.length > 0 && <button className="btn btn--block" style={{ marginTop: 8 }} onClick={() => load(rows[rows.length - 1].id)}>Load older</button>}
    </Card>
  );
}
