import { useEffect } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { ease } from '../lib/motion';
import { useWaitlist } from '../waitlist';
import { WaitlistForm } from './WaitlistForm';

const perks = ['Early access before the public launch', 'Lessons in Yoruba, Hausa, Igbo, Swahili, Zulu and Amharic', 'One email when we open. No spam'];

/** The waitlist screen. A centred card on desktop, a bottom sheet on phones. */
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
        <motion.div
          className="wlm"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={{ duration: 0.2 }}
          onMouseDown={close}
        >
          <motion.div
            className="wlm__card"
            role="dialog"
            aria-modal="true"
            aria-labelledby="wlm-title"
            initial={{ opacity: 0, y: 60 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: 40 }}
            transition={{ duration: 0.4, ease }}
            onMouseDown={(e) => e.stopPropagation()}
          >
            <span className="wlm__grip" aria-hidden />
            <button type="button" className="wlm__x" onClick={close} aria-label="Close">
              ✕
            </button>
            <div className="wlm__head">
              <img src="/brand/zualingo-mark.png" alt="" width={44} height={41} />
              <p className="eyebrow">EARLY ACCESS</p>
              <h2 id="wlm-title" className="wlm__title">
                Join the Zualingo waitlist
              </h2>
              <p className="wlm__text">Leave your email and we’ll let you in as soon as the app is ready.</p>
            </div>
            <WaitlistForm source={`modal:${source}`} />
            <ul className="wlm__perks">
              {perks.map((p) => (
                <li key={p}>
                  <span aria-hidden>✓</span>
                  {p}
                </li>
              ))}
            </ul>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}
