import { Link } from 'react-router-dom';

export function Logo({ light }: { light?: boolean }) {
  return (
    <Link to="/" className={`logo ${light ? 'logo--light' : ''}`} aria-label="Zualingo home">
      <img src="/brand/symbol.webp" alt="" width={34} height={34} />
      <span className="logo__name">Zualingo</span>
    </Link>
  );
}
