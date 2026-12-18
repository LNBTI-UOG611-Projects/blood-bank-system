/** Honest label while the screens show rows from `rails demo:seed` (removed with `rails demo:clear`). */
export default function DemoDataNote({ show }) {
  if (!show) return null;
  return (
    <p className="alert alert--info demo-note" role="note">
      <strong>Synthetic demo data.</strong> Units and requests marked DEMO- come from the demo seed, not from the
      Technician or Hospital screens yet. The same screens will show real records with no code change.
    </p>
  );
}
