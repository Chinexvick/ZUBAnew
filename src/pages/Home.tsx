import { useRef } from 'react';
import { motion, useScroll, useTransform } from 'framer-motion';
import { Phone } from '../components/Phone';
import { Photo } from '../components/Photo';
import { WaitlistForm } from '../components/WaitlistForm';
import { features, languages, places, steps } from '../content/site';
import { fadeUp, pop, scaleIn, stagger, viewport, wordReveal } from '../lib/motion';

const headline = 'Learn any African language. Speak it like home.'.split(' ');

function Hero() {
  const ref = useRef<HTMLElement>(null);
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start start', 'end start'] });
  const yL = useTransform(scrollYProgress, [0, 1], [0, 70]);
  const yR = useTransform(scrollYProgress, [0, 1], [0, 130]);
  const yC = useTransform(scrollYProgress, [0, 1], [0, 40]);

  return (
    <section className="hero" ref={ref}>
      <div className="hero__glow hero__glow--a" aria-hidden />
      <div className="hero__glow hero__glow--b" aria-hidden />
      <div className="hero__inner">
        <motion.div className="hero__copy" variants={stagger(0.08, 0.15)} initial="hidden" animate="show">
          <motion.span className="pill" variants={fadeUp}>
            <i /> Waitlist now open
          </motion.span>
          <h1 className="hero__title" aria-label="Learn any African language. Speak it like home.">
            {headline.map((w, i) => (
              <motion.span key={i} className="word" variants={wordReveal} aria-hidden>
                {w}{' '}
              </motion.span>
            ))}
          </h1>
          <motion.p className="hero__lead" variants={fadeUp}>
            Bite-sized lessons, culture and rewards in one app. Join the waitlist and be first through the door.
          </motion.p>
          <motion.div variants={fadeUp} className="hero__form">
            <WaitlistForm source="hero" />
            <p className="hero__fine">Free to join. One email when we launch.</p>
          </motion.div>
        </motion.div>

        <div className="hero__phones" aria-hidden={false}>
          <div className="hero__ph hero__ph--l"><motion.div style={{ y: yL }}>
            <motion.div initial={{ opacity: 0, y: 80, rotate: -12 }} animate={{ opacity: 1, y: 0, rotate: -7 }} transition={{ duration: 1, delay: 0.5, ease: [0.22, 1, 0.36, 1] }}>
              <Phone eager name="q2" alt="Zualingo country screen" />
            </motion.div>
          </motion.div></div>
          <div className="hero__ph hero__ph--c"><motion.div style={{ y: yC }}>
            <motion.div initial={{ opacity: 0, y: 100 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 1, delay: 0.35, ease: [0.22, 1, 0.36, 1] }}>
              <motion.div animate={{ y: [0, -10, 0] }} transition={{ duration: 5, repeat: Infinity, ease: 'easeInOut' }}>
                <Phone eager name="welcome" alt="Zualingo welcome screen" />
              </motion.div>
            </motion.div>
          </motion.div></div>
          <div className="hero__ph hero__ph--r"><motion.div style={{ y: yR }}>
            <motion.div initial={{ opacity: 0, y: 80, rotate: 12 }} animate={{ opacity: 1, y: 0, rotate: 7 }} transition={{ duration: 1, delay: 0.65, ease: [0.22, 1, 0.36, 1] }}>
              <Phone eager name="q1sel" alt="Zualingo goal screen" />
            </motion.div>
          </motion.div></div>
        </div>
      </div>
    </section>
  );
}

function Languages() {
  const row = [...languages, ...languages];
  return (
    <section className="langs" aria-label="Languages we are building for">
      <p className="langs__label">Building for languages across the continent</p>
      <div className="langs__track">
        <ul>
          {row.map((l, i) => (
            <li key={i} aria-hidden={i >= languages.length || undefined}>
              {l}
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}

function Features() {
  return (
    <section className="sec" id="features">
      <motion.div className="sec__head" variants={stagger(0.08)} initial="hidden" whileInView="show" viewport={viewport}>
        <motion.p className="eyebrow" variants={fadeUp}>
          WHY ZUALINGO
        </motion.p>
        <motion.h2 variants={fadeUp}>Made to feel like home</motion.h2>
        <motion.p className="sec__sub" variants={fadeUp}>
          Language learning that is warm, quick and rooted in Africa.
        </motion.p>
      </motion.div>
      <motion.div className="cards" variants={stagger(0.12)} initial="hidden" whileInView="show" viewport={viewport}>
        {features.map((f) => (
          <motion.article key={f.title} className="card" variants={scaleIn} whileHover={{ y: -6 }}>
            <motion.span className="card__icon" variants={pop}>
              {f.icon}
            </motion.span>
            <h3>{f.title}</h3>
            <p>{f.desc}</p>
          </motion.article>
        ))}
      </motion.div>
    </section>
  );
}

function Places() {
  const row = [...places, ...places];
  return (
    <section className="sec sec--places" id="places">
      <motion.div className="sec__head" variants={stagger(0.08)} initial="hidden" whileInView="show" viewport={viewport}>
        <motion.p className="eyebrow" variants={fadeUp}>
          EXPLORE AFRICA
        </motion.p>
        <motion.h2 variants={fadeUp}>Every language has a place</motion.h2>
        <motion.p className="sec__sub" variants={fadeUp}>
          From Lagos to Cape Town, Marrakech to Zanzibar. Learn the words and the world behind them.
        </motion.p>
      </motion.div>
      <div className="marquee">
        <ul className="marquee__track">
          {row.map((p, i) => (
            <li key={i} className="place" aria-hidden={i >= places.length || undefined}>
              <Photo id={p.id} alt={p.alt} w={700} />
              <span className="place__label">
                <strong>{p.city}</strong>
                {p.country}
              </span>
            </li>
          ))}
        </ul>
      </div>
      <p className="credit">Photos from Pexels.</p>
    </section>
  );
}

function How() {
  return (
    <section className="sec" id="how">
      <motion.div className="sec__head" variants={stagger(0.08)} initial="hidden" whileInView="show" viewport={viewport}>
        <motion.p className="eyebrow" variants={fadeUp}>
          SIMPLE
        </motion.p>
        <motion.h2 variants={fadeUp}>How Zualingo works</motion.h2>
        <motion.p className="sec__sub" variants={fadeUp}>
          Get started in 3 simple steps.
        </motion.p>
      </motion.div>
      <div className="how">
        {steps.map((s, i) => (
          <motion.div key={s.n} className={`how__row ${i % 2 ? 'how__row--rev' : ''}`} variants={stagger(0.12)} initial="hidden" whileInView="show" viewport={viewport}>
            <motion.div className="how__text" variants={fadeUp}>
              <motion.span className="how__num" variants={pop}>
                {s.n}
              </motion.span>
              <h3>{s.title}</h3>
              <p>{s.desc}</p>
            </motion.div>
            <motion.div className="how__shot" variants={scaleIn}>
              <Phone name={s.img} alt={`Zualingo screen: ${s.title}`} />
            </motion.div>
          </motion.div>
        ))}
      </div>
    </section>
  );
}

function FinalCta() {
  return (
    <section className="final" id="waitlist">
      <motion.div className="final__card" variants={scaleIn} initial="hidden" whileInView="show" viewport={viewport}>
        <div className="final__ring final__ring--1" aria-hidden />
        <div className="final__ring final__ring--2" aria-hidden />
        <img src="/brand/symbol.webp" alt="" width={64} height={64} className="final__logo" />
        <h2>Be first to learn with Zualingo</h2>
        <p>Join the waitlist and we'll email you the moment the app opens.</p>
        <WaitlistForm source="footer-cta" variant="dark" />
      </motion.div>
    </section>
  );
}

export default function Home() {
  return (
    <>
      <Hero />
      <Languages />
      <Features />
      <Places />
      <How />
      <FinalCta />
    </>
  );
}
