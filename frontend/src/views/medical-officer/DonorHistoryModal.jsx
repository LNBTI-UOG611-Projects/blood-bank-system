import Modal from "../../components/Modal";
import { EmptyState } from "../../components/ui";
import { DEFERRAL_CATEGORIES } from "../../utils/schema";
import { campDate } from "./format";

/** "View full history" (Figma frame 28): every donation, and the deferrals technicians recorded (read-only, FR-23). */
export default function DonorHistoryModal({ donor, onClose }) {
  return (
    <Modal title={`Donation history – ${donor.fullName}`} size="lg" onClose={onClose}
      description={`${donor.donorCode} · ${donor.donationsCount} completed donation(s). Read-only: technicians record donations and deferrals.`}>
      <h3 className="history-title">Donations</h3>
      {donor.history.length ? (
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th scope="col">Date</th>
                <th scope="col">Where</th>
                <th scope="col" className="num">Volume</th>
                <th scope="col">Pre-check</th>
                <th scope="col">Result</th>
              </tr>
            </thead>
            <tbody>
              {donor.history.map((h) => (
                <tr key={h.id}>
                  <td style={{ whiteSpace: "nowrap" }}>{campDate(h.collectedAt, true)}</td>
                  <td>{h.bloodBankName?.replace(" (synthetic)", "")}{h.campName && <span className="muted">{h.campName}</span>}</td>
                  <td className="num">{h.volumeMl ? `${h.volumeMl} ml` : "—"}</td>
                  <td>{h.precheckOutcome === "passed" ? "Passed" : "Deferred"}</td>
                  <td><span className={`badge badge--${h.status === "completed" ? "green" : "gray"}`}>{h.status === "completed" ? "Completed" : "Incomplete"}</span></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : (
        <EmptyState icon="heart" title="No donations yet" text="Donations recorded by technicians appear here." />
      )}

      <h3 className="history-title">Deferrals</h3>
      {donor.deferrals.length ? (
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th scope="col">Category</th>
                <th scope="col">From</th>
                <th scope="col">Until</th>
                <th scope="col">Status</th>
                <th scope="col">Recorded by</th>
              </tr>
            </thead>
            <tbody>
              {donor.deferrals.map((f) => (
                <tr key={f.id}>
                  <td>{DEFERRAL_CATEGORIES[f.categoryCode] || f.categoryCode}</td>
                  <td style={{ whiteSpace: "nowrap" }}>{campDate(f.startDate, true)}</td>
                  <td style={{ whiteSpace: "nowrap" }}>{f.endDate ? campDate(f.endDate, true) : "No end date"}</td>
                  <td><span className={`badge badge--${f.active ? "amber" : "gray"}`}>{f.active ? "Active" : "Ended"}</span></td>
                  <td>{f.recordedByName || "—"}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : (
        <p className="muted">No deferrals recorded.</p>
      )}

      <div className="modal-actions">
        <button type="button" className="btn btn--ghost" onClick={onClose}>Close</button>
      </div>
    </Modal>
  );
}
