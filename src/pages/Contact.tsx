import { Link, useLocation } from 'react-router-dom';
import { ContactForm } from '../components/ContactForm';
import { Icon } from '../components/Icon';
import { PageHero } from '../components/PageHero';
import { Section } from '../components/ui';
import { usePageMeta } from '../lib/usePageMeta';

const EMAIL = 'info@zubatoken.com';

export default function Contact() {
  usePageMeta();
  const { search } = useLocation();
  const topic = new URLSearchParams(search).get('topic') === 'api' ? 'API & Enterprise' : undefined;

  return (
    <>
      <PageHero
        eyebrow="CONTACT"
        title="Let’s talk."
        lead="A partnership idea, an enterprise request, a story about your roots, or just a question about the app. Send us a message and a real person on our team will reply."
      />

      <Section>
        <div className="contact">
          <div className="contact__form card">
            <h2 className="card__title">Send us a message</h2>
            <ContactForm defaultTopic={topic} />
          </div>

          <aside className="contact__side">
            <a className="scard" href={`mailto:${EMAIL}`}>
              <span className="fcard__icon">
                <Icon name="mail" />
              </span>
              <span className="scard__body">
                <span className="scard__title">Prefer email?</span>
                <span className="scard__text">{EMAIL}</span>
                <span className="scard__cta">
                  Write to us <Icon name="arrow" size={14} />
                </span>
              </span>
            </a>
            <Link to="/developers" className="scard">
              <span className="fcard__icon">
                <Icon name="link" />
              </span>
              <span className="scard__body">
                <span className="scard__title">Zualingo API</span>
                <span className="scard__text">Bring African languages into your product. Coming soon.</span>
                <span className="scard__cta">
                  See plans <Icon name="arrow" size={14} />
                </span>
              </span>
            </Link>
            <Link to="/help" className="scard">
              <span className="fcard__icon">
                <Icon name="book" />
              </span>
              <span className="scard__body">
                <span className="scard__title">Help center</span>
                <span className="scard__text">Quick answers about the app, Premium and ZUBA.</span>
                <span className="scard__cta">
                  Browse answers <Icon name="arrow" size={14} />
                </span>
              </span>
            </Link>
          </aside>
        </div>
      </Section>
    </>
  );
}
