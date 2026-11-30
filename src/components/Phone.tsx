export function Phone({ name, className = "", alt, eager }: { name: string; className?: string; alt: string; eager?: boolean }) {
  return (
    <div className={`phone ${className}`}>
      <img src={`/assets/app/${name}.webp`} alt={alt} width={270} height={585} loading={eager ? "eager" : "lazy"} decoding="async" />
    </div>
  );
}
