import { useState, type FormEvent } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { ease } from '../lib/motion';

export const TOPICS = ['General question', 'Partnerships', 'API & Enterprise', 'Press & media', 'Support', 'Feedback'];

type State = { kind: 'idle' } | { kind: 'sending' } | { kind: 'sent' } | { kind: 'error'; message: string };

/** Contact form. Messages are saved to Neon through /api/contact. */
export function ContactForm({ defaultTopic = 'General question' }: { defaultTopic?: string }) {
  const [state, setState] = useState<State>({ kind: 'idle' });
  const [form, setForm] = useState({ name: '', email: '', company: '', topic: TOPICS.includes(defaultTopic) ? defaultTopic : TOPICS[0], message: '', hp: '' });
  const set = (k: keyof typeof form) => (e: { target: { value: string } }) => setForm((f) => ({ ...f, [k]: e.target.value }));

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (state.kind === 'sending') return;
    setState({ kind: 'sending' });
    try {
      const res = await fetch('/api/contact', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(form) });
      const data = await res.json().catch(() => ({}));
      setState(res.ok ? { kind: 'sent' } : { kind: 'error', message: data.error || 'Something went wrong. Please try again.' });
    } catch {
      setState({ kind: 'error', message: 'Network problem. Check your connection and try again.' });
    }
  };

  return (
    <div className="lform">
      <AnimatePresence mode="wait" initial={false}>
        {state.kind === 'sent' ? (
          <motion.div key="sent" className="lform__sent" role="status" initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.4, ease }}>
            <span className="lform__tick" aria-hidden>
              ✓
            </span>
            <h3>Message received</h3>
            <p>Thank you, {form.name.split(' ')[0] || 'friend'}. Someone from our team will reply to {form.email} soon.</p>
          </motion.div>
        ) : (
          <motion.form key="form" className="lform__grid" onSubmit={submit} noValidate exit={{ opacity: 0, y: -10 }}>
            <label className="lform__field">
              <span className="lform__label">Full name</span>
              <input className="lform__input" name="name" autoComplete="name" placeholder="Adaeze Okafor" value={form.name} onChange={set('name')} required />
            </label>
            <label className="lform__field">
              <span className="lform__label">Email address</span>
              <input className="lform__input" type="email" name="email" autoComplete="email" placeholder="you@example.com" value={form.email} onChange={set('email')} required />
            </label>
            <label className="lform__field">
              <span className="lform__label">Company (optional)</span>
              <input className="lform__input" name="company" autoComplete="organization" placeholder="Your company or school" value={form.company} onChange={set('company')} />
            </label>
            <label className="lform__field">
              <span className="lform__label">What is it about?</span>
              <select className="lform__input" name="topic" value={form.topic} onChange={set('topic')}>
                {TOPICS.map((t) => (
                  <option key={t}>{t}</option>
                ))}
              </select>
            </label>
            <label className="lform__field lform__field--full">
              <span className="lform__label">Message</span>
              <textarea className="lform__input" name="message" rows={6} placeholder="Tell us what you have in mind…" value={form.message} onChange={set('message')} required />
            </label>
            <input className="wlf__hp" tabIndex={-1} autoComplete="off" aria-hidden name="website" value={form.hp} onChange={set('hp')} />
            {state.kind === 'error' && (
              <p className="wlf__err lform__field--full" role="alert">
                {state.message}
              </p>
            )}
            <div className="lform__actions">
              <button type="submit" className="btn btn--green lform__btn" disabled={state.kind === 'sending'}>
                {state.kind === 'sending' ? <span className="wlf__spin" aria-label="Sending" /> : 'Send message'}
              </button>
            </div>
          </motion.form>
        )}
      </AnimatePresence>
    </div>
  );
}
