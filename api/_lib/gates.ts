// The engine's five release gates (nuru/platform/gates.py), evaluated with the same rules:
//   1 Data integrity       engine check (provenance, licences, no train/test leakage, no open flags)
//                           + every training source still allowed by today's policy and switches
//   2 Native validation    enough independent NATIVE reviewers, mean score >= min, reviewers agree
//                           (spread), gold checks passed, no open disputes
//   3 Independent comparison  compared with other systems on the same test set, within the allowed
//                           gap of the best one, with a written error analysis
//   4 Benchmark & safety   meets the language threshold, not worse than the current live model
//                           (champion), safety checks done
//   5 Release & security   engine verified the signed artifact (Ed25519 + ML-DSA-65) and a rollback
//                           target, and two different admins approved
import { sql } from './server.js';
import { loadState, decide, catalogue } from './state.js';

export type Gate = { gate: number; name: string; passed: boolean; detail: string; reasons?: string[]; evidence?: Record<string, any> };
export type GatedModel = Record<string, any> & { gates: Gate[]; approvals: Record<string, any>[]; all_passed: boolean };

export async function features(): Promise<Record<string, any>> {
  const [f] = await sql`select value from settings where key = 'features'`;
  return (f?.value as Record<string, any>) || {};
}
export async function releaseRules(): Promise<Record<string, any>> {
  const [f] = await sql`select value from settings where key = 'release'`;
  return (f?.value as Record<string, any>) || {};
}

const SCORE: Record<string, number> = { correct: 5, fixed: 3, wrong_text: 2, wrong: 1, bad_audio: 1 };
const mean = (a: number[]) => (a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0);
const pstdev = (a: number[]) => { if (a.length < 2) return 0; const m = mean(a); return Math.sqrt(mean(a.map((x) => (x - m) ** 2))); };

export async function computeGates(names?: string[]): Promise<GatedModel[]> {
  const st = await loadState();
  const R = await releaseRules();
  const models = names ? await sql`select * from models where name = any(${names})` : await sql`select * from models order by task, language, name`;
  const all = await sql`select name, task, language, value, status from models`;
  const eng = await sql`select model, gate, passed, reasons, evidence, reported_by, at from engine_gates`;
  const manual = await sql`select model, gate, passed, evidence, decided_by from gates`;
  const appr = await sql`select a.model, u.email, u.name, a.note, a.at from approvals a join admin_users u on u.id = a.user_id order by a.at`;
  const langs = await sql`select code, benchmark_min from lang_settings`;
  const benchMin = Object.fromEntries(langs.map((l) => [l.code, l.benchmark_min]));
  const ans = await sql`
    select i.model, i.id as item, i.kind, i.reference, i.output, i.adjudicated, a.user_id, a.verdict, a.rating,
           (i.language = any(u.native_of)) as native
    from review_items i join review_answers a on a.item_id = i.id join admin_users u on u.id = a.user_id
    where i.model is not null and a.verdict <> 'skip' and i.status <> 'archived'`;
  const srcLic = Object.fromEntries(catalogue.sources.map((s) => [s.name, s.licence]));
  const pct = (v: number) => `${(v * 100).toFixed(1)}%`;

  return models.map((m) => {
    const gates: Gate[] = [];
    const E = (g: number) => eng.find((x) => x.model === m.name && x.gate === g);

    // 1 ─ data integrity
    const sources: string[] = (m.metrics?.sources as string[]) || [];
    const blocked = sources.filter((s) => !decide(st, s, srcLic[s] || 'review', [s]).enabled);
    const e1 = E(1);
    const r1: string[] = [...((e1?.reasons as string[]) || [])];
    if (!e1) r1.push("waiting for the engine's data-integrity check");
    if (blocked.length) r1.push(`training source switched off now: ${blocked.join(', ')}`);
    gates.push({ gate: 1, name: 'Data integrity', passed: !!e1?.passed && !blocked.length, reasons: r1, evidence: e1?.evidence,
      detail: r1.length ? r1.join('; ') : `Engine checked ${e1!.evidence?.train ?? '?'} training / ${e1!.evidence?.test ?? '?'} test items: no leakage, provenance complete, licences allowed` });

    // 2 ─ native validation
    const isVoice = m.task === 'tts';
    const minRev = Number(isVoice ? R.tts_min_reviewers ?? 10 : R.text_min_reviewers ?? 2);
    const nat = ans.filter((a) => a.model === m.name && a.native);
    const byRev = new Map<number, number[]>();
    for (const a of nat) {
      const sc = a.kind === 'voice' ? Number(a.rating) : SCORE[a.verdict as string];
      if (sc) byRev.set(a.user_id as number, [...(byRev.get(a.user_id as number) || []), sc]);
    }
    const means = [...byRev.values()].map(mean);
    const mMean = mean(means), spread = pstdev(means);
    const gold = nat.filter((a) => a.reference && a.reference === a.output);
    const goldRate = gold.length ? gold.filter((a) => a.verdict === 'correct').length / gold.length : null;
    const perItem = new Map<number, Set<string>>();
    for (const a of nat) {
      if (a.adjudicated) continue;
      const v = a.verdict === 'correct' ? 'ok' : 'bad';
      perItem.set(a.item as number, new Set([...(perItem.get(a.item as number) || []), v]));
    }
    const disputes = [...perItem.values()].filter((s) => s.size > 1).length;
    const r2: string[] = [];
    if (byRev.size < minRev) r2.push(`${byRev.size} native reviewers < ${minRev} required`);
    if (means.length && mMean < Number(R.min_mean ?? 4)) r2.push(`mean native score ${mMean.toFixed(2)} < ${R.min_mean ?? 4}`);
    if (spread > Number(R.max_spread ?? 1.25)) r2.push(`reviewers disagree (spread ${spread.toFixed(2)} > ${R.max_spread ?? 1.25}); adjudicate first`);
    if (goldRate !== null && goldRate < Number(R.gold_min ?? 0.8)) r2.push(`gold-check pass rate ${pct(goldRate)} < ${pct(Number(R.gold_min ?? 0.8))}`);
    if (disputes) r2.push(`${disputes} open disputes (reviewers disagree on an item); adjudicate in Native review → Results`);
    gates.push({ gate: 2, name: 'Native validation', passed: r2.length === 0, reasons: r2,
      evidence: { reviewers: byRev.size, mean: +mMean.toFixed(3), spread: +spread.toFixed(3), reviews: nat.length, gold: goldRate, disputes },
      detail: r2.length ? r2.join('; ') : `${byRev.size} native reviewers · mean ${mMean.toFixed(2)}/5 · spread ${spread.toFixed(2)}${goldRate !== null ? ` · gold ${pct(goldRate)}` : ''}` });

    // 3 ─ independent comparison
    const e3 = E(3);
    const r3: string[] = [...((e3?.reasons as string[]) || [])].filter((x) => !/error analysis/.test(x));
    const analysis = (m.error_analysis as string) || '';
    if (!e3) r3.push('waiting for the engine to compare this model with other systems on the same test set');
    if (!analysis) r3.push('no written error analysis yet');
    gates.push({ gate: 3, name: 'Independent comparison', passed: !!e3 && r3.length === 0, reasons: r3, evidence: { ...(e3?.evidence || {}), error_analysis: analysis },
      detail: r3.length ? r3.join('; ') : 'Compared on the same test set; within the allowed gap of the best system; error analysis written' });

    // 4 ─ benchmark & safety
    const r4: string[] = [];
    const bar = benchMin[m.language as string] ?? (m.task === 'detect' ? R.bench_min_detect : m.task === 'restore' ? R.bench_min_restore : null);
    const v = m.value as number | null;
    const champ = all.find((x) => x.task === m.task && x.language === m.language && x.status === 'live' && x.name !== m.name);
    if (v === null || v === undefined) r4.push('no benchmark result');
    else {
      if (bar !== null && bar !== undefined && v < Number(bar)) r4.push(`${pct(v)} misses the language threshold ${pct(Number(bar))}`);
      if (champ && champ.value !== null && v < Number(champ.value)) r4.push(`${pct(v)} worse than champion ${champ.name} (${pct(Number(champ.value))})`);
    }
    const safety = manual.find((g) => g.model === m.name && g.gate === 4);
    if (!safety) r4.push('safety checks not done');
    else if (!safety.passed) r4.push(`safety failed: ${safety.evidence?.note ?? ''}`);
    gates.push({ gate: 4, name: 'Benchmark & safety', passed: r4.length === 0, reasons: r4,
      evidence: { value: v, threshold: bar, champion: champ ? { name: champ.name, value: champ.value } : null, safety: safety ? { by: safety.decided_by, note: safety.evidence?.note } : null },
      detail: r4.length ? r4.join('; ') : `${pct(v!)} meets the threshold${champ ? ` and the champion ${champ.name}` : ' (first release for this language)'} · safety confirmed by ${safety!.decided_by}` });

    // 5 ─ release & security
    const e5 = E(5);
    const a = appr.filter((x) => x.model === m.name);
    const r5: string[] = [...((e5?.reasons as string[]) || [])];
    if (!e5) r5.push('engine has not signed and verified the artifact yet');
    if (a.length < 2) r5.push(`${a.length}/2 admin approvals`);
    gates.push({ gate: 5, name: 'Release & security', passed: !!e5?.passed && a.length >= 2, reasons: r5,
      evidence: { ...(e5?.evidence || {}), approvals: a.map((x) => x.name || x.email) },
      detail: r5.length ? r5.join('; ') : `Signed artifact verified (key ${e5!.evidence?.key_id ?? '?'}) · rollback ${e5!.evidence?.rollback_to ?? 'first release'} · approved by ${a.map((x) => x.name || x.email).join(', ')}` });

    return { ...m, gates, approvals: a, all_passed: gates.every((g) => g.passed) };
  });
}
