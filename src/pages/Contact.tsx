import { Link } from 'react-router-dom';
import { Icon } from '../components/Icon';
import { JoinButton } from '../components/JoinButton';
import { PageHero } from '../components/PageHero';
import { Section } from '../components/ui';
import { usePageMeta } from '../lib/usePageMeta';

const EMAIL = 'info@zubatoken.com';

export default function Contact() {
  usePageMeta();
  return (
    <>
      <PageHero
        eyebrow="CONTACT"
        title="We’d love to hear from you."
        lead="Questions about the waitlist, partnership ideas or feedback: send us an email and we’ll get back to you."
      />

      <Section>
        <div className="contact contact--simple">
          <a className="scard" href={`mailto:${EMAIL}`}>
            <span className="fcard__icon">
              <Icon name="mail" />
            </span>
            <span className="scard__body">
              <span className="scard__title">Email us</span>
              <span className="scard__text">{EMAIL}</span>
              <span className="scard__cta">
                Write to us <Icon name="arrow" size={14} />
              </span>
            </span>
          </a>
          <Link to="/help" className="scard">
            <span className="fcard__icon">
              <Icon name="book" />
            </span>
            <span className="scard__body">
              <span className="scard__title">Help center</span>
              <span className="scard__text">Quick answers about the app, languages, Premium and ZUBA.</span>
              <span className="scard__cta">
                Browse answers <Icon name="arrow" size={14} />
              </span>
            </span>
          </Link>
          <div className="scard">
            <span className="fcard__icon">
              <Icon name="spark" />
            </span>
            <span className="scard__body">
              <span className="scard__title">Waiting for the app?</span>
              <span className="scard__text">Join the waitlist and we’ll email you when it opens.</span>
              <JoinButton source="contact" className="btn btn--green scard__btn">
                Join the waitlist
              </JoinButton>
            </span>
          </div>
        </div>
      </Section>
    </>
  );
}
