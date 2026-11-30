import { Link } from 'react-router-dom';
import { Logo } from './Logo';
import { useWaitlist } from '../waitlist';

export function Footer() {
  const wl = useWaitlist();
  return (
    <footer className="footer">
      <div className="footer__inner">
        <div className="footer__brand">
          <Logo light />
          <p>Learn any African language, one small win at a time.</p>
          <button className="btn btn--white" onClick={() => wl.open('footer')}>
            Join the waitlist
          </button>
        </div>
        <nav className="footer__links" aria-label="Footer">
          <a href="/#features">Features</a>
          <a href="/#how">How it works</a>
          <a href="/#places">Places</a>
          <Link to="/privacy">Privacy</Link>
        </nav>
      </div>
      <p className="footer__copy">© {new Date().getFullYear()} Zualingo. All rights reserved.</p>
    </footer>
  );
}
