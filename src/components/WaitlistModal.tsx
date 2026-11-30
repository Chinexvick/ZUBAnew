import { useEffect } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { ease } from '../lib/motion';
import { useWaitlist } from '../waitlist';
import { WaitlistForm } from './WaitlistForm';

const perks = ['Early access before everyone else', 'First look at new lessons and features', 'Help shape which languages come first'];

export function WaitlistModal() {
  const { isOpen, close, source } = useWaitlist();

  useEffect(() => {
    if (!isOpen) return;
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && close();
    document.addEventListener('keydown', onKey);
    const prev = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      document.removeEventListener('keydown', onKey);
      document.body.style.overflow = prev;
    };
  }, [isOpen, close]);

  return (
    <AnimatePresence>
      {isOpen && (
        <motion.div className="modal" initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.25 }} onMouseDown={close}>
          <motion.div
            className="modal__card"
            role="dialog"
            aria-modal="true"
            aria-labelledby="wl-title"
            initial={{ opacity: 0, y: 40, scale: 0.94 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 24, scale: 0.97 }}
            transition={{ duration: 0.5, ease }}
            onMouseDown={(e) => e.stopPropagation()}
          >
            <button className="modal__x" onClick={close} aria-label="Close">
              ✕
            </button>
            <div className="modal__art" aria-hidden>
              <span className="modal__ring modal__ring--1" />
              <span className="modal__ring modal__ring--2" />
              <motion.img src="/brand/symbol.webp" alt="" width={84} height={84} animate={{ y: [0, -8, 0] }} transition={{ duration: 3.2, repeat: Infinity, ease: 'easeInOut' }} />
            </div>
            <p className="eyebrow">EARLY ACCESS</p>
            <h2 id="wl-title" className="modal__title">
              Be first to learn an African language with Zualingo
            </h2>
            <p className="modal__lead">Join the waitlist and we'll let you in the moment the app opens.</p>
            <WaitlistForm source={`modal:${source}`} />
            <ul className="modal__perks">
              {perks.map((p, i) => (
                <motion.li key={p} initial={{ opacity: 0, x: -10 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: 0.25 + i * 0.09, duration: 0.5, ease }}>
                  <span>✓</span>
                  {p}
                </motion.li>
              ))}
            </ul>
            <p className="modal__fine">No spam. One email when we launch. Unsubscribe any time.</p>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}
