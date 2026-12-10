/** "Page 2 of 5 · 87 results" with Previous / Next buttons. */
export default function Pagination({ page, pages, total, onChange, noun = "results" }) {
  if (!total) return null;

  return (
    <nav className="pagination" aria-label="Pages">
      <span className="pagination__info">
        Page {page} of {Math.max(pages, 1)} · {total} {noun}
      </span>
      <div className="pagination__buttons">
        <button type="button" className="btn btn--ghost btn--sm" disabled={page <= 1} onClick={() => onChange(page - 1)}>
          ← Previous
        </button>
        <button type="button" className="btn btn--ghost btn--sm" disabled={page >= pages} onClick={() => onChange(page + 1)}>
          Next →
        </button>
      </div>
    </nav>
  );
}
