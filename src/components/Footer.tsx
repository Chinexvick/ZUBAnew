import { SocialLinks } from './Socials';
import { motion } from 'framer-motion';
import { Link } from 'react-router-dom';
import { fadeIn, fadeUp, stagger } from '../lib/motion';
import { JoinButton } from './JoinButton';

const cols = [
  { title: 'Product', links: [['Explore', '/explore'], ['Community', '/community'], ['Nuru AI', '/nuru'], ['Pricing', '/pricing'], ['Nuru API', '/developers']] },
  { title: 'Company', links: [['About', '/about'], ['Contact', '/contact'], ['Blog', '/blog']] },
  { title: 'Resources', links: [['Help center', '/help'], ['Privacy', '/privacy'], ['Terms', '/terms'], ['Visit ZUBA website', 'https://zubatoken.com']] },
];

export function Footer() {
  return (
    <motion.footer
      className="footer"
      variants={stagger(0.1)}
      initial="hidden"
      whileInView="show"
      viewport={{ once: true, amount: 0.15 }}
    >
      <div className="footer__inner">
        <motion.div className="footer__brand" variants={fadeUp}>
          <div className="footer__logo">
            <img className="footer__logo-mark" src="/brand/zualingo-mark.png" alt="" width={34} height={32} draggable={false} />
            <span className="footer__logo-name">Zualingo</span>
          </div>
          <p className="footer__tag">Your gateway to everything Africa.</p>
          <SocialLinks className="socials--footer" />
        </motion.div>

        <motion.div className="footer__badges" variants={fadeUp}>
          <JoinButton source="footer" className="btn btn--green footer__join" />
        </motion.div>

        <motion.div className="footer__cols" variants={stagger(0.1, 0.1)}>
          {cols.map((c) => (
            <motion.div key={c.title} className="footer__col" variants={fadeUp}>
              <h2>{c.title}</h2>
              <ul>
                {c.links.map(([label, href]) => (
                  <li key={label}>
                    {href.startsWith('http') ? (
                      <a href={href} target="_blank" rel="noopener noreferrer">
                        {label}
                      </a>
                    ) : (
                      <Link to={href}>{label}</Link>
                    )}
                  </li>
                ))}
              </ul>
            </motion.div>
          ))}
        </motion.div>
      </div>

      <motion.div className="footer__bottom" variants={fadeIn}>
        <div className="footer__rule" />
        <div className="footer__legal">
          <span>© 2026 Zualingo. All rights reserved.</span>
          <a className="footer__zuba" href="https://zubatoken.com" target="_blank" rel="noopener noreferrer">
            <img src="/brand/zuba-logo@2x.png" alt="" width={18} height={18} /> Powered by ZUBA token
          </a>
          <span className="footer__legal-links">
            <Link to="/privacy">Privacy</Link> • <Link to="/terms">Terms</Link>
          </span>
        </div>
      </motion.div>
    </motion.footer>
  );
}
