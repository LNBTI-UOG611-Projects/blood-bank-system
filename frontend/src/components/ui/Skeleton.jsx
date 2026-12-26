import "./ui.css";

/** Grey shimmering bars shown while data loads (instead of an empty space). */
export function Skeleton({ width = "100%", height }) {
  return <span className="skeleton" style={{ width, height }} aria-hidden="true" />;
}

/** Placeholder rows for a table that is loading. */
export function SkeletonRows({ rows = 5, cols = 4 }) {
  return Array.from({ length: rows }, (_, r) => (
    <tr key={r} aria-hidden="true">
      {Array.from({ length: cols }, (_, c) => (
        <td key={c}>
          <Skeleton width={c === 0 ? "70%" : "50%"} />
        </td>
      ))}
    </tr>
  ));
}
