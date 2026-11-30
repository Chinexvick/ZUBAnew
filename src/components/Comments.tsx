import { useEffect, useState, type FormEvent } from 'react';

type Comment = { id: number; name: string; body: string; created_at: string };

const fmt = (iso: string) =>
  new Date(iso).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });

/** Reader comments for a blog post, stored in Neon via /api/comments. */
export function Comments({ slug }: { slug: string }) {
  const [comments, setComments] = useState<Comment[] | null>(null);
  const [name, setName] = useState('');
  const [body, setBody] = useState('');
  const [hp, setHp] = useState('');
  const [status, setStatus] = useState<{ kind: 'idle' | 'sending' | 'error' | 'done'; msg?: string }>({ kind: 'idle' });

  useEffect(() => {
    let alive = true;
    fetch(`/api/comments?slug=${encodeURIComponent(slug)}`)
      .then((r) => (r.ok ? r.json() : { comments: [] }))
      .then((d) => alive && setComments(d.comments || []))
      .catch(() => alive && setComments([]));
    return () => {
      alive = false;
    };
  }, [slug]);

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!name.trim()) return setStatus({ kind: 'error', msg: 'Please add your name.' });
    if (body.trim().length < 2) return setStatus({ kind: 'error', msg: 'Please write a comment.' });
    setStatus({ kind: 'sending' });
    try {
      const res = await fetch('/api/comments', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ slug, name, body, hp }),
      });
      const data = await res.json().catch(() => ({}));
      if (!res.ok) return setStatus({ kind: 'error', msg: data.error || 'Something went wrong. Please try again.' });
      if (data.comment) setComments((c) => [data.comment, ...(c || [])]);
      setBody('');
      setStatus({ kind: 'done', msg: 'Thanks! Your comment is live.' });
    } catch {
      setStatus({ kind: 'error', msg: 'Something went wrong. Please try again.' });
    }
  }

  const count = comments?.length ?? 0;
  return (
    <section className="comments" aria-labelledby="comments-title">
      <h2 id="comments-title" className="comments__title">
        Comments{count ? ` (${count})` : ''}
      </h2>
      <form className="comments__form" onSubmit={submit} noValidate>
        <input
          className="comments__input"
          type="text"
          placeholder="Your name"
          aria-label="Your name"
          maxLength={60}
          value={name}
          onChange={(e) => setName(e.target.value)}
          autoComplete="name"
        />
        <textarea
          className="comments__input comments__textarea"
          placeholder="Share your thoughts, a memory or a word in your language…"
          aria-label="Your comment"
          maxLength={1500}
          rows={4}
          value={body}
          onChange={(e) => setBody(e.target.value)}
        />
        <input className="wlf__hp" tabIndex={-1} autoComplete="off" aria-hidden="true" value={hp} onChange={(e) => setHp(e.target.value)} name="website" />
        <div className="comments__row">
          <p className={`comments__status comments__status--${status.kind}`} role="status">
            {status.msg}
          </p>
          <button className="btn btn--green comments__btn" type="submit" disabled={status.kind === 'sending'}>
            {status.kind === 'sending' ? 'Posting…' : 'Post comment'}
          </button>
        </div>
      </form>
      {comments === null ? (
        <p className="comments__empty">Loading comments…</p>
      ) : count === 0 ? (
        <p className="comments__empty">No comments yet. Be the first to share your thoughts.</p>
      ) : (
        <ul className="comments__list">
          {comments.map((c) => (
            <li key={c.id} className="comment">
              <span className="comment__avatar" aria-hidden>
                {c.name.trim().charAt(0).toUpperCase()}
              </span>
              <div>
                <p className="comment__head">
                  <strong>{c.name}</strong> <time dateTime={c.created_at}>{fmt(c.created_at)}</time>
                </p>
                <p className="comment__body">{c.body}</p>
              </div>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}
