/** Page numbers for a list: 1 … 4 5 6 … 12. Gaps keep the row short on a phone. */
function pageItems(page, pages) {
  if (pages <= 7) return Array.from({ length: pages }, (_, i) => i + 1);
  const items = [1];
  const from = Math.max(2, page - 1);
  const to = Math.min(pages - 1, page + 1);
  if (from > 2) items.push("gap-start");
  for (let p = from; p <= to; p += 1) items.push(p);
  if (to < pages - 1) items.push("gap-end");
  items.push(pages);
  return items;
}

/** "Page 2 of 5 · 87 results", Previous / page numbers / Next. Hidden when the list is empty. */
export default function Pagination({ page, pages, total, onChange, noun = "results" }) {
  if (!total) return null;
  const last = Math.max(pages, 1);

  return (
    <nav className="pagination" aria-label="Pages">
      <span className="pagination__info">
        Page {page} of {last} · {total} {noun}
      </span>
      {last > 1 && (
        <div className="pagination__buttons">
          <button type="button" className="btn btn--ghost btn--sm" disabled={page <= 1} onClick={() => onChange(page - 1)}
            aria-label="Previous page">
            ← <span className="pagination__word">Previous</span>
          </button>
          {pageItems(page, last).map((item) =>
            typeof item === "number" ? (
              <button key={item} type="button" className={`btn btn--sm pagination__page${item === page ? " is-current" : ""}`}
                aria-current={item === page ? "page" : undefined} aria-label={`Page ${item}`} onClick={() => onChange(item)}>
                {item}
              </button>
            ) : (
              <span key={item} className="pagination__gap" aria-hidden="true">…</span>
            )
          )}
          <button type="button" className="btn btn--ghost btn--sm" disabled={page >= last} onClick={() => onChange(page + 1)}
            aria-label="Next page">
            <span className="pagination__word">Next</span> →
          </button>
        </div>
      )}
    </nav>
  );
}
