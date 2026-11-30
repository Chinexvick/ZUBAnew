import { useState } from 'react';
import { AnimatePresence, motion, useMotionValueEvent, useScroll } from 'framer-motion';
import { Link, NavLink } from 'react-router-dom';
import { useWaitlist } from '../waitlist';
import { ease } from '../lib/motion';
import { Logo } from './Logo';

const links = [
  { label: 'Explore', href: '/explore' },
  { label: 'Community', href: '/community' },
  { label: 'Nuru AI', href: '/nuru' },
  { label: 'Pricing', href: '/pricing' },
  { label: 'API', href: '/developers' },
  { label: 'Blog', href: '/blog' },
];

export function Nav() {
  const [scrolled, setScrolled] = useState(false);
  const [open, setOpen] = useState(false);
  const { scrollY } = useScroll();
  const wl = useWaitlist();

  useMotionValueEvent(scrollY, 'change', (y) => setScrolled(y > 8));

  return (
    <motion.header
      className={`nav ${scrolled ? 'nav--scrolled' : ''}`}
      initial={{ y: -72, opacity: 0 }}
      animate={{ y: 0, opacity: 1 }}
      transition={{ duration: 0.7, ease }}
    >
      <div className="nav__inner">
        <Logo />

        <nav className="nav__tabs" aria-label="Primary">
          {links.map((l) => (
            <NavLink
              key={l.href}
              to={l.href}
              // Hash links all point at "/", so only real pages get the active style.
              className={({ isActive }) => (isActive && !l.href.includes('#') ? 'is-active' : undefined)}
            >
              {l.label}
            </NavLink>
          ))}
        </nav>

        <div className="nav__cta">
          <motion.button type="button" className="btn btn--green" onClick={() => wl.open('nav')} whileHover={{ scale: 1.05 }} whileTap={{ scale: 0.97 }}>
            Join waitlist
          </motion.button>
        </div>

        <button
          type="button"
          className="nav__burger"
          aria-label={open ? 'Close menu' : 'Open menu'}
          aria-expanded={open}
          onClick={() => setOpen((v) => !v)}
        >
          <motion.span animate={{ rotate: open ? 90 : 0 }} transition={{ duration: 0.25 }}>
            {open ? '✕' : '☰'}
          </motion.span>
        </button>
      </div>

      <AnimatePresence>
        {open && (
          <motion.div
            className="menu"
            initial={{ height: 0, opacity: 0 }}
            animate={{ height: 'auto', opacity: 1 }}
            exit={{ height: 0, opacity: 0 }}
            transition={{ duration: 0.3, ease }}
          >
            <div className="menu__list">
              {links.map((l) => (
                <Link key={l.href} to={l.href} className="menu__link" onClick={() => setOpen(false)}>
                  {l.label}
                </Link>
              ))}
              <button
                type="button"
                className="btn btn--green menu__cta"
                onClick={() => {
                  setOpen(false);
                  wl.open('menu');
                }}
              >
                Join waitlist
              </button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </motion.header>
  );
}
