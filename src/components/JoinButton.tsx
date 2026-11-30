import type { ReactNode } from 'react';
import { motion } from 'framer-motion';
import { useWaitlist } from '../waitlist';

/** Any "Join the waitlist" call to action: opens the waitlist screen. */
export function JoinButton({ source, className = 'btn btn--green', children = 'Join the waitlist →' }: { source: string; className?: string; children?: ReactNode }) {
  const { open } = useWaitlist();
  return (
    <motion.button type="button" className={className} onClick={() => open(source)} whileHover={{ scale: 1.05 }} whileTap={{ scale: 0.97 }}>
      {children}
    </motion.button>
  );
}
