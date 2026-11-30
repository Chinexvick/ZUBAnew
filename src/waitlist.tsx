import { createContext, useContext, useState, type ReactNode } from 'react';

type Ctx = { open: (source?: string) => void; close: () => void; isOpen: boolean; source: string };
const WaitlistCtx = createContext<Ctx>({ open: () => {}, close: () => {}, isOpen: false, source: 'site' });

export const useWaitlist = () => useContext(WaitlistCtx);

export function WaitlistProvider({ children }: { children: ReactNode }) {
  const [isOpen, setOpen] = useState(false);
  const [source, setSource] = useState('site');
  return (
    <WaitlistCtx.Provider
      value={{
        isOpen,
        source,
        open: (s = 'site') => {
          setSource(s);
          setOpen(true);
        },
        close: () => setOpen(false),
      }}
    >
      {children}
    </WaitlistCtx.Provider>
  );
}

export type JoinState =
  | { kind: 'idle' }
  | { kind: 'loading' }
  | { kind: 'done'; position?: number; already: boolean }
  | { kind: 'error'; message: string };

export const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

export async function joinWaitlist(email: string, source: string, hp = ''): Promise<JoinState> {
  if (!EMAIL_RE.test(email.trim())) return { kind: 'error', message: 'Please enter a valid email address.' };
  try {
    const res = await fetch('/api/waitlist', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: email.trim(), source, hp }),
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) return { kind: 'error', message: data.error || 'Something went wrong. Please try again.' };
    return { kind: 'done', position: data.position, already: !!data.already };
  } catch {
    return { kind: 'error', message: 'Network problem. Check your connection and try again.' };
  }
}
