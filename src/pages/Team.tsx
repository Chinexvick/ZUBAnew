import { useState } from 'react';
import { useData } from '../App';
import { api, ago } from '../api';
import { Card, CopyBox, Empty, Field, LangPicker, Modal, Pill, Seg, Switch, useToast } from '../ui';

const ROLE_TEXT: Record<string, string> = {
  admin: 'Full control: switches, keys, releases, team.',
  reviewer: 'Reviews only their assigned languages. Sees nothing else.',
  viewer: 'Can look at everything, cannot change anything.',
};

export default function Team() {
  const { d, me, admin } = useData();
  const [invite, setInvite] = useState(false);
  const [edit, setEdit] = useState<any>(null);
  const [link, setLink] = useState<{ email: string; url: string } | null>(null);
  const names = Object.fromEntries(d.languages.map((l: any) => [l.code, l.name]));
  const groups: [string, any[]][] = [
    ['Native reviewers', d.team.filter((u: any) => u.role === 'reviewer')],
    ['Admins', d.team.filter((u: any) => u.role === 'admin')],
    ['Viewers', d.team.filter((u: any) => u.role === 'viewer')],
  ];
  const coverage = new Map<string, number>();
  for (const u of d.team) if (u.active && u.role !== 'viewer') for (const c of u.native_of || []) coverage.set(c, (coverage.get(c) || 0) + 1);
  const need = d.models.filter((m: any) => m.language !== 'multi').map((m: any) => m.language).filter((c: string, i: number, a: string[]) => a.indexOf(c) === i);
  return (
    <>
      <div className="hero hero--sm">
        <div className="spread wrap-sm">
          <div>
            <h2>Reviewers & team</h2>
            <p>Invite native speakers to check Nuru's work in their language. Text models need {d.release.text_min_reviewers} native reviewers and voices {d.release.tts_min_reviewers} native listeners before they can go live.</p>
          </div>
          {admin && <button className="btn btn--mint" onClick={() => setInvite(true)}>Invite someone</button>}
        </div>
      </div>
      {link && (
        <Card title="Send this invitation link" sub={`Share it privately with ${link.email} (WhatsApp, SMS or email). It works once and expires in 7 days.`}>
          <CopyBox text={link.url} label="Copy link" />
          <div className="row" style={{ marginTop: 10 }}>
            <a className="btn btn--sm btn--mint" href={`https://wa.me/?text=${encodeURIComponent(`You've been invited to review Nuru in your language. Set your password here (works once, 7 days): ${link.url}`)}`} target="_blank" rel="noreferrer noopener">Share on WhatsApp</a>
            <button className="btn btn--sm" onClick={() => setLink(null)}>Done</button>
          </div>
        </Card>
      )}
      <Card title="Native reviewer coverage" sub="Languages with models waiting, and how many native reviewers each has.">
        <div className="chips">
          {need.map((c: string) => {
            const n = coverage.get(c) || 0;
            return <span key={c} className={`chip ${n >= d.release.text_min_reviewers ? 'chip--ok' : n ? 'chip--half' : 'chip--none'}`}>{names[c] || c} · {n}/{d.release.text_min_reviewers}</span>;
          })}
        </div>
      </Card>
      {groups.map(([title, users]) => (
        <Card key={title} title={`${title} (${users.length})`}>
          {users.length ? (
            <div className="list">
              {users.map((u: any) => (
                <div className="li" key={u.id}>
                  <div className="avatar">{(u.name || u.email)[0].toUpperCase()}</div>
                  <div className="li__main">
                    <div className="li__title">
                      {u.name || u.email}
                      {u.pending && <Pill tone="amber">Invite pending</Pill>}
                      {!u.active && <Pill tone="off">Off</Pill>}
                      {u.totp_enabled && <Pill tone="mint" dot={false}>2-step</Pill>}
                      {u.id === undefined ? null : u.email === me.email && <Pill dot={false}>You</Pill>}
                    </div>
                    <div className="li__meta">{u.email}{u.role === 'reviewer' && u.languages.length ? ` · reviews ${u.languages.map((c: string) => names[c] || c).join(', ')}` : ''}</div>
                    <div className="li__why">{u.native_of?.length ? `Native: ${u.native_of.map((c: string) => names[c] || c).join(', ')} · ` : ''}{u.reviews} reviews · last seen {ago(u.last_seen)}</div>
                  </div>
                  {admin && <button className="btn btn--sm" onClick={() => setEdit(u)}>Manage</button>}
                </div>
              ))}
            </div>
          ) : <Empty title={`No ${title.toLowerCase()} yet`}>{title === 'Native reviewers' ? 'Invite speakers of Yoruba, Twi, Hausa, Igbo… to start.' : ''}</Empty>}
        </Card>
      ))}
      {invite && <InviteModal names={names} onClose={() => setInvite(false)} onLink={(email, token) => setLink({ email, url: `${location.origin}/?invite=${token}` })} />}
      {edit && <EditModal u={edit} isMe={edit.email === me.email} onClose={() => setEdit(null)} onLink={(email, token) => setLink({ email, url: `${location.origin}/?invite=${token}` })} />}
    </>
  );
}

function InviteModal({ onClose, onLink }: { names: Record<string, string>; onClose: () => void; onLink: (email: string, token: string) => void }) {
  const { d, reload } = useData();
  const toast = useToast();
  const [f, setF] = useState({ name: '', email: '', role: 'reviewer' as 'admin' | 'reviewer' | 'viewer', languages: [] as string[], native_of: [] as string[] });
  const [err, setErr] = useState('');
  const all = d.languages.map((l: any) => ({ code: l.code, name: l.name }));
  return (
    <Modal title="Invite someone" sub="They get a one-time link to choose their own password. You never see it." onClose={onClose} wide>
      <form onSubmit={async (e) => {
        e.preventDefault(); setErr('');
        try {
          const langs = f.role === 'reviewer' ? [...new Set([...f.languages, ...f.native_of])] : f.languages;
          const r = await api('/api/admin?action=team.invite', { body: { ...f, languages: langs } });
          await reload(); toast('Invitation created'); onLink(f.email, r.token); onClose();
        } catch (x) { setErr((x as Error).message); }
      }}>
        {err && <div className="err">{err}</div>}
        <div className="grid grid--2">
          <Field label="Name"><input className="input" value={f.name} onChange={(e) => setF({ ...f, name: e.target.value })} required /></Field>
          <Field label="Email"><input className="input" type="email" value={f.email} onChange={(e) => setF({ ...f, email: e.target.value })} required /></Field>
        </div>
        <Field label="Role" hint={ROLE_TEXT[f.role]}><Seg value={f.role} onChange={(v) => setF({ ...f, role: v })} options={[['reviewer', 'Native reviewer'], ['admin', 'Admin'], ['viewer', 'Viewer']]} /></Field>
        <Field label="Native speaker of" hint="Only native answers count for the release gate."><LangPicker all={all} value={f.native_of} onChange={(v) => setF({ ...f, native_of: v })} /></Field>
        {f.role === 'reviewer' && <Field label="Also allowed to review (optional)"><LangPicker all={all} value={f.languages} onChange={(v) => setF({ ...f, languages: v })} /></Field>}
        <div className="row row--end"><button type="button" className="btn" onClick={onClose}>Cancel</button><button className="btn btn--deep">Create invitation</button></div>
      </form>
    </Modal>
  );
}

function EditModal({ u, isMe, onClose, onLink }: { u: any; isMe: boolean; onClose: () => void; onLink: (email: string, token: string) => void }) {
  const { d, reload } = useData();
  const toast = useToast();
  const [role, setRole] = useState(u.role);
  const [langs, setLangs] = useState<string[]>(u.languages || []);
  const [native, setNative] = useState<string[]>(u.native_of || []);
  const [active, setActive] = useState<boolean>(u.active);
  const [err, setErr] = useState('');
  const all = d.languages.map((l: any) => ({ code: l.code, name: l.name }));
  return (
    <Modal title={u.name || u.email} sub={u.email} onClose={onClose} wide>
      {err && <div className="err">{err}</div>}
      {!isMe && <Field label="Role" hint={ROLE_TEXT[role]}><Seg value={role} onChange={setRole} options={[['reviewer', 'Native reviewer'], ['admin', 'Admin'], ['viewer', 'Viewer']]} /></Field>}
      <Field label="Native speaker of"><LangPicker all={all} value={native} onChange={setNative} /></Field>
      {role === 'reviewer' && <Field label="Languages they review"><LangPicker all={all} value={langs} onChange={setLangs} /></Field>}
      {!isMe && <div className="ctl__row"><div><b>Account active</b><span>Turning off signs them out everywhere.</span></div><Switch on={active} onChange={setActive} label="Active" /></div>}
      <div className="row row--end" style={{ marginTop: 14 }}>
        {!isMe && <button className="btn btn--danger" onClick={async () => {
          try { const r = await api('/api/admin?action=team.reset', { body: { id: u.id } }); await reload(); onLink(u.email, r.token); toast('New set-up link created'); onClose(); } catch (x) { setErr((x as Error).message); }
        }}>Reset password</button>}
        <button className="btn" onClick={onClose}>Cancel</button>
        <button className="btn btn--deep" onClick={async () => {
          try {
            await api('/api/admin?action=team.update', { body: { id: u.id, ...(isMe ? {} : { role, active }), languages: role === 'reviewer' ? [...new Set([...langs, ...native])] : langs, native_of: native } });
            await reload(); toast('Saved'); onClose();
          } catch (x) { setErr((x as Error).message); }
        }}>Save</button>
      </div>
    </Modal>
  );
}
