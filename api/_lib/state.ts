// Effective on/off decisions, matching nuru/platform/switches.py in the engine:
// item switch > source switch > data policy (licence class allowed by the policy level).
import catalogue from './catalogue.js';
import { sql } from './server.js';

export type Level = 'commercial' | 'open' | 'all';
export const LEVELS: Record<Level, string[]> = { commercial: ['yes'], open: ['yes', 'review'], all: ['yes', 'review', 'no'] };

export async function loadState() {
  const [pol] = await sql`select value from settings where key = 'policy'`;
  const policy = ((pol?.value as Level) || 'open') as Level;
  const rows = await sql`select kind, name, enabled, reason, updated_at, updated_by from switches`;
  const src: Record<string, any> = {};
  const itm: Record<string, any> = {};
  for (const r of rows) (r.kind === 'source' ? src : itm)[r.name as string] = r;
  return { policy, src, itm };
}

function licenceClass(l: string): string {
  return ['yes', 'review', 'no'].includes(l) ? l : 'review';
}

export function decide(
  st: Awaited<ReturnType<typeof loadState>>,
  name: string,
  licence: string,
  sources: string[],
): { enabled: boolean; why: string } {
  if (st.itm[name]) return { enabled: st.itm[name].enabled, why: `switched ${st.itm[name].enabled ? 'on' : 'off'} manually` };
  for (const s of sources) {
    if (st.src[s]) return { enabled: st.src[s].enabled, why: `source switched ${st.src[s].enabled ? 'on' : 'off'} manually` };
  }
  const lc = licenceClass(licence);
  const on = LEVELS[st.policy].includes(lc);
  return { enabled: on, why: `policy '${st.policy}' ${on ? 'allows' : 'excludes'} licence class '${lc}'` };
}

export function engineConfig(st: Awaited<ReturnType<typeof loadState>>) {
  const sources: Record<string, boolean> = {};
  const items: Record<string, boolean> = {};
  for (const [k, v] of Object.entries(st.src)) sources[k] = v.enabled;
  for (const [k, v] of Object.entries(st.itm)) items[k] = v.enabled;
  return { policy: st.policy, sources, items };
}

export { catalogue };
