import { useState } from 'react';
import { AnimatePresence, motion, useMotionValueEvent, useScroll } from 'framer-motion';
import { ease } from '../lib/motion';
import { Logo } from './Logo';
import { useWaitlist } from '../waitlist';

const links = [
  { label: 'Features', href: '/#features' },
  { label: 'How it works', href: '/#how' },
  { label: 'Places', href: '/#places' },
];

export function Nav() {
  const [scrolled, setScrolled] = useState(false);
  const [open, setOpen] = useState(false);
  const { scrollY } = useScroll();
  const wl = useWaitlist();
  useMotionValueEvent(scrollY, 'change', (y) => setScrolled(y > 8));

  return (
    <motion.header className={`nav ${scrolled ? 'nav--scrolled' : ''}`} initial={{ y: -72, opacity: 0 }} animate={{ y: 0, opacity: 1 }} transition={{ duration: 0.7, ease }}>
      <div className="nav__inner">
        <Logo />
        <nav className="nav__tabs" aria-label="Primary">
          {links.map((l) => (
            <a key={l.href} href={l.href}>
              {l.label}
            </a>
          ))}
        </nav>
        <motion.button className="btn btn--green nav__cta" whileHover={{ scale: 1.05 }} whileTap={{ scale: 0.97 }} onClick={() => wl.open('nav')}>
          Join the waitlist
        </motion.button>
        <button type="button" className="nav__burger" aria-label={open ? 'Close menu' : 'Open menu'} aria-expanded={open} onClick={() => setOpen((v) => !v)}>
          {open ? '✕' : '☰'}
        </button>
      </div>
      <AnimatePresence>
        {open && (
          <motion.div className="menu" initial={{ height: 0, opacity: 0 }} animate={{ height: 'auto', opacity: 1 }} exit={{ height: 0, opacity: 0 }} transition={{ duration: 0.3, ease }}>
            <div className="menu__list">
              {links.map((l) => (
                <a key={l.href} href={l.href} className="menu__link" onClick={() => setOpen(false)}>
                  {l.label}
                </a>
              ))}
              <button
                className="btn btn--green menu__cta"
                onClick={() => {
                  setOpen(false);
                  wl.open('menu');
                }}
              >
                Join the waitlist
              </button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </motion.header>
  );
}
