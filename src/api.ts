export class ApiError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

export async function api<T = any>(path: string, init: { method?: string; body?: unknown } = {}): Promise<T> {
  const method = init.method || (init.body !== undefined ? 'POST' : 'GET');
  const r = await fetch(path, {
    method,
    credentials: 'same-origin',
    headers: method === 'GET' ? {} : { 'content-type': 'application/json', 'x-nuru-csrf': '1' },
    body: init.body !== undefined ? JSON.stringify(init.body) : undefined,
  });
  let data: any = {};
  try {
    data = await r.json();
  } catch {
    /* empty */
  }
  if (!r.ok) throw new ApiError(r.status, data.error || `Request failed (${r.status})`);
  return data as T;
}

export const ago = (t?: string | null) => {
  if (!t) return '—';
  const s = (Date.now() - new Date(t).getTime()) / 1000;
  if (s < 60) return 'just now';
  if (s < 3600) return `${Math.floor(s / 60)} min ago`;
  if (s < 86400) return `${Math.floor(s / 3600)} h ago`;
  return new Date(t).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });
};
