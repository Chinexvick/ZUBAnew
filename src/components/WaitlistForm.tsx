import { useState, type FormEvent } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { ease } from '../lib/motion';
import { joinWaitlist, type JoinState } from '../waitlist';

/** Email + Join form used in the waitlist section and the waitlist screen. Saves to Neon via /api/waitlist. */
export function WaitlistForm({ source, autoFocus }: { source: string; autoFocus?: boolean }) {
  const [email, setEmail] = useState('');
  const [hp, setHp] = useState('');
  const [state, setState] = useState<JoinState>({ kind: 'idle' });
  const id = `wl-${source.replace(/[^a-z0-9]/gi, '-')}`;

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (state.kind === 'loading') return;
    setState({ kind: 'loading' });
    setState(await joinWaitlist(email, source, hp));
  };

  return (
    <div className="wlf">
      <AnimatePresence mode="wait" initial={false}>
        {state.kind === 'done' ? (
          <motion.div
            key="done"
            className="wlf__done"
            role="status"
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.4, ease }}
          >
            <span className="wlf__tick" aria-hidden>
              ✓
            </span>
            <span>
              <strong>{state.already ? 'You’re already on the list' : 'You’re on the list'}</strong>
              {state.position ? ` You’re number ${state.position.toLocaleString()} in line.` : ''} We’ll email you
              when Zualingo opens.
            </span>
          </motion.div>
        ) : (
          <motion.form key="form" className="wlf__form" onSubmit={submit} noValidate exit={{ opacity: 0, y: -8 }}>
            <label htmlFor={id} className="sr-only">
              Email address
            </label>
            <input
              id={id}
              type="email"
              inputMode="email"
              autoComplete="email"
              placeholder="Enter your email"
              className={`wlf__input ${state.kind === 'error' ? 'is-error' : ''}`}
              value={email}
              autoFocus={autoFocus}
              onChange={(e) => {
                setEmail(e.target.value);
                if (state.kind === 'error') setState({ kind: 'idle' });
              }}
              aria-invalid={state.kind === 'error'}
              aria-describedby={state.kind === 'error' ? `${id}-err` : undefined}
              disabled={state.kind === 'loading'}
            />
            {/* Bots fill this hidden field; people never see it. */}
            <input
              className="wlf__hp"
              tabIndex={-1}
              autoComplete="off"
              aria-hidden
              name="website"
              value={hp}
              onChange={(e) => setHp(e.target.value)}
            />
            <button type="submit" className="btn btn--green wlf__btn" disabled={state.kind === 'loading'}>
              {state.kind === 'loading' ? <span className="wlf__spin" aria-label="Joining" /> : 'Join waitlist'}
            </button>
          </motion.form>
        )}
      </AnimatePresence>
      {state.kind === 'error' && (
        <p id={`${id}-err`} className="wlf__err" role="alert">
          {state.message}
        </p>
      )}
    </div>
  );
}
