import { Link } from 'react-router-dom';
import { ApiPlans } from '../pages/Developers';
import { SectionHead } from './SectionHead';

/** Home-page API section; full details live on /developers. */
export function ApiTeaser() {
  return (
    <section className="section section--api wrap" id="api">
      <SectionHead
        eyebrow="ZUALINGO API · COMING SOON"
        title="Bring African languages into your product"
        subtitle="Translation, pronunciation, lessons and culture for developers, schools and businesses."
      />
      <ApiPlans />
      <p className="dev__note">
        <Link to="/developers">Learn more about the Zualingo API →</Link>
      </p>
    </section>
  );
}
