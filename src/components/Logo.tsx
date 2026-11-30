import { Link } from 'react-router-dom';

export function Logo() {
  return (
    <Link to="/" className="logo" aria-label="Zualingo home">
      <img className="logo__mark" src="/brand/zualingo-mark.png" alt="" width={34} height={32} draggable={false} />
      <span className="logo__name">Zualingo</span>
    </Link>
  );
}
