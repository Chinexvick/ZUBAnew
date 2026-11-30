import { useState, type FormEvent } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { ease } from '../lib/motion';
import { joinWaitlist, type JoinState } from '../waitlist';

export function WaitlistForm({ source, variant = 'light' }: { source: string; variant?: 'light' | 'dark' }) {
  const [email, setEmail] = useState('');
  const [hp, setHp] = useState('');
  const [state, setState] = useState<JoinState>({ kind: 'idle' });

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (state.kind === 'loading') return;
    setState({ kind: 'loading' });
    setState(await joinWaitlist(email, source, hp));
  };

  return (
    <div className={`wl wl--${variant}`}>
      <AnimatePresence mode="wait" initial={false}>
        {state.kind === 'done' ? (
          <motion.div
            key="done"
            className="wl__done"
            initial={{ opacity: 0, scale: 0.92, y: 12 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            transition={{ duration: 0.5, ease }}
            role="status"
          >
            <motion.span
              className="wl__tick"
              initial={{ scale: 0 }}
              animate={{ scale: 1 }}
              transition={{ type: 'spring', stiffness: 320, damping: 14, delay: 0.1 }}
            >
              <svg viewBox="0 0 24 24" width="26" height="26" fill="none" stroke="currentColor" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round">
                <motion.path d="M5 12.5l4.5 4.5L19 7.5" initial={{ pathLength: 0 } as never} animate={{ pathLength: 1 } as never} transition={{ duration: 0.5, delay: 0.25 }} />
              </svg>
            </motion.span>
            <div>
              <strong>{state.already ? "You're already on the list!" : "You're on the list!"}</strong>
              <span>
                {state.position ? `You are #${state.position.toLocaleString()} in line. ` : ''}
                We'll email you the moment Zualingo opens.
              </span>
            </div>
          </motion.div>
        ) : (
          <motion.form key="form" className="wl__form" onSubmit={submit} noValidate initial={false} exit={{ opacity: 0, y: -8 }}>
            <label className="sr-only" htmlFor={`wl-${source}`}>
              Email address
            </label>
            <input
              id={`wl-${source}`}
              className={`wl__input ${state.kind === 'error' ? 'is-error' : ''}`}
              type="email"
              inputMode="email"
              autoComplete="email"
              placeholder="Enter your email"
              value={email}
              onChange={(e) => {
                setEmail(e.target.value);
                if (state.kind === 'error') setState({ kind: 'idle' });
              }}
              aria-invalid={state.kind === 'error'}
              aria-describedby={state.kind === 'error' ? `wl-err-${source}` : undefined}
              disabled={state.kind === 'loading'}
            />
            {/* Honeypot: real people never see or fill this. */}
            <input className="wl__hp" tabIndex={-1} autoComplete="off" aria-hidden value={hp} onChange={(e) => setHp(e.target.value)} name="website" />
            <motion.button type="submit" className="wl__btn" whileHover={{ scale: 1.03 }} whileTap={{ scale: 0.97 }} disabled={state.kind === 'loading'}>
              {state.kind === 'loading' ? <span className="wl__spin" aria-label="Joining" /> : 'Join'}
            </motion.button>
            <AnimatePresence>
              {state.kind === 'error' && (
                <motion.p id={`wl-err-${source}`} className="wl__err" role="alert" initial={{ opacity: 0, y: -4 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0 }}>
                  {state.message}
                </motion.p>
              )}
            </AnimatePresence>
          </motion.form>
        )}
      </AnimatePresence>
    </div>
  );
}
