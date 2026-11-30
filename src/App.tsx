import { MotionConfig, motion, useScroll, useSpring } from 'framer-motion';
import { Link, Route, Routes } from 'react-router-dom';
import { Nav } from './components/Nav';
import { Footer } from './components/Footer';
import { ScrollManager } from './components/ScrollManager';
import { WaitlistModal } from './components/WaitlistModal';
import { WaitlistProvider } from './waitlist';
import Home from './pages/Home';
import Privacy from './pages/Privacy';

function NotFound() {
  return (
    <section className="legal" style={{ textAlign: 'center' }}>
      <h1>Page not found</h1>
      <p>
        <Link to="/">Back to Zualingo</Link>
      </p>
    </section>
  );
}

export default function App() {
  const { scrollYProgress } = useScroll();
  const scaleX = useSpring(scrollYProgress, { stiffness: 120, damping: 28, restDelta: 0.001 });

  return (
    <WaitlistProvider>
      <ScrollManager />
      <MotionConfig reducedMotion="user">
        <motion.div className="progress" style={{ scaleX }} aria-hidden />
        <div className="page">
          <Nav />
          <main>
            <Routes>
              <Route path="/" element={<Home />} />
              <Route path="/privacy" element={<Privacy />} />
              <Route path="*" element={<NotFound />} />
            </Routes>
          </main>
          <Footer />
        </div>
        <WaitlistModal />
      </MotionConfig>
    </WaitlistProvider>
  );
}
