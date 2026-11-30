import { useState } from 'react';

const url = (id: number, w: number) => `https://images.pexels.com/photos/${id}/pexels-photo-${id}.jpeg?auto=compress&cs=tinysrgb&w=${w}`;

/** Pexels photo with a brand-gradient fallback if it can't load. */
export function Photo({ id, alt, className = '', priority, w = 900 }: { id: number; alt: string; className?: string; priority?: boolean; w?: number }) {
  const [failed, setFailed] = useState(false);
  return (
    <span className={`photo ${failed ? 'photo--failed' : ''} ${className}`}>
      {!failed && (
        <img
          src={url(id, w)}
          srcSet={`${url(id, 480)} 480w, ${url(id, w)} ${w}w`}
          sizes="(min-width: 900px) 400px, 70vw"
          alt={alt}
          loading={priority ? 'eager' : 'lazy'}
          decoding="async"
          onError={() => setFailed(true)}
        />
      )}
    </span>
  );
}
