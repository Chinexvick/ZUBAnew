// The five release gates, computed from live data (same order as nuru/platform/gates.py):
//   1 Data        every training source is allowed right now (policy + switches)
//   2 Native      enough distinct NATIVE reviewers checked its output, and enough of it passed
//   3 Evaluation  measured quality on held-out data clears the bar for its task
//   4 Safety      an admin confirmed the safety / security checks (manual)
//   5 Release     two different admins approved (the proposer cannot approve)
import { sql } from './server.js';
import { loadState, decide, catalogue } from './state.js';

export type Gate = { gate: number; name: string; passed: boolean; detail: string };

export async function features(): Promise<Record<string, any>> {
  const [f] = await sql`select value from settings where key = 'features'`;
  return (f?.value as Record<string, any>) || {};
}

export type GatedModel = Record<string, any> & { gates: Gate[]; approvals: Record<string, any>[]; all_passed: boolean };

export async function computeGates(names?: string[]): Promise<GatedModel[]> {
  const st = await loadState();
  const f = await features();
  const minRev = Number(f.min_reviewers ?? 2);
  const pass = Number(f.review_pass_rate ?? 0.9);
  const mos = Number(f.voice_min_mos ?? 4);
  const models = names
    ? await sql`select * from models where name = any(${names})`
    : await sql`select * from models order by task, language, name`;
  const manual = await sql`select model, gate, passed, evidence, decided_by, decided_at from gates`;
  const appr = await sql`select a.model, u.email, u.name, a.note, a.at from approvals a join admin_users u on u.id = a.user_id order by a.at`;
  const rev = await sql`
    select i.model, count(distinct a.user_id) filter (where i.language = any(u.native_of)) as natives,
           count(*) filter (where a.verdict = 'correct') as ok,
           count(*) filter (where a.verdict in ('wrong','fixed','bad_audio','wrong_text')) as bad,
           avg(a.rating) filter (where a.rating is not null) as mos,
           count(distinct i.id) as items
    from review_items i join review_answers a on a.item_id = i.id join admin_users u on u.id = a.user_id
    where i.model is not null and a.verdict <> 'skip'
    group by i.model`;
  const rmap = Object.fromEntries(rev.map((r) => [r.model, r]));
  const srcLic = Object.fromEntries(catalogue.sources.map((s) => [s.name, s.licence]));

  return models.map((m) => {
    const gates: Gate[] = [];
    const sources: string[] = (m.metrics?.sources as string[]) || [];
    const blocked = sources.filter((s) => !decide(st, s, srcLic[s] || 'review', [s]).enabled);
    gates.push({ gate: 1, name: 'Data', passed: sources.length > 0 && blocked.length === 0,
      detail: !sources.length ? 'No data lineage recorded' : blocked.length ? `Switched off: ${blocked.join(', ')}` : `All sources allowed (${sources.join(', ')})` });

    const r = rmap[m.name as string];
    const natives = Number(r?.natives || 0);
    const ok = Number(r?.ok || 0), bad = Number(r?.bad || 0);
    const rate = ok + bad ? ok / (ok + bad) : 0;
    const isVoice = m.task === 'tts';
    const g2 = isVoice ? natives >= minRev && Number(r?.mos || 0) >= mos : natives >= minRev && rate >= pass;
    gates.push({ gate: 2, name: 'Native review', passed: g2,
      detail: !r ? `Waiting for ${minRev} native reviewers` : isVoice
        ? `${natives}/${minRev} native reviewers · MOS ${Number(r.mos || 0).toFixed(2)} (need ${mos})`
        : `${natives}/${minRev} native reviewers · ${(rate * 100).toFixed(1)}% correct over ${ok + bad} answers (need ${pass * 100}%)` });

    const bar = m.task === 'detect' ? Number(f.eval_min_detect ?? 0.95) : m.task === 'restore' ? Number(f.eval_min_restore ?? 0.9) : null;
    const v = m.value as number | null;
    const g3 = bar === null ? v !== null : v !== null && v >= bar;
    gates.push({ gate: 3, name: 'Evaluation', passed: g3,
      detail: v === null ? 'No test score yet' : `${m.metric} ${(v * 100).toFixed(1)}%${bar !== null ? ` (need ${(bar * 100).toFixed(0)}%)` : ''}` });

    const g4 = manual.find((g) => g.model === m.name && g.gate === 4);
    gates.push({ gate: 4, name: 'Safety', passed: !!g4?.passed,
      detail: g4 ? `${g4.passed ? 'Confirmed' : 'Rejected'} by ${g4.decided_by}${g4.evidence?.note ? `: ${g4.evidence.note}` : ''}` : 'Admin must confirm safety checks' });

    const a = appr.filter((x) => x.model === m.name);
    gates.push({ gate: 5, name: 'Release', passed: a.length >= 2,
      detail: a.length ? `${a.length}/2 approvals: ${a.map((x) => x.name || x.email).join(', ')}` : 'Needs 2 different admins to approve' });

    return { ...m, gates, approvals: a, all_passed: gates.every((g) => g.passed) };
  });
}
