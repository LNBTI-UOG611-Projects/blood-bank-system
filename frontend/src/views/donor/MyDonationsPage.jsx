import useLoader from "../../controllers/useLoader";
import { apiError, getMyDonations } from "../../services/donor.service";
import "./donor.css";

const showDate = (value) => (value ? value.slice(0, 10) : "—");

/** Donor > My donations (history, last donation, next eligible date). */
export default function MyDonationsPage() {
  const result = useLoader(() => getMyDonations(), "my-donations");
  const donations = result.data?.donations || [];
  const summary = result.data?.summary;

  return (
    <>
      <section className="donor-head">
        <h2>My donations</h2>
        <p>Your donation record and when you can donate again.</p>
      </section>

      {summary && (
        <section className="donor-card">
          <p><strong>{summary.total}</strong> completed donations · <strong>{(summary.totalVolumeMl / 1000).toFixed(1)} L</strong> donated</p>
          <p>Last donation: <strong>{showDate(summary.lastDonation)}</strong> · Next eligible: <strong>{showDate(summary.nextEligible)}</strong></p>
        </section>
      )}

      <section className="donor-card">
        <h3>Donation history</h3>
        {result.loading && !result.data && <p className="donor-empty">Loading…</p>}
        {result.error && !result.data && <p className="donor-empty">{apiError(result.error).message}</p>}
        {result.data && !donations.length && <p className="donor-empty">No donations yet.</p>}
        {donations.length > 0 && (
         <div className="donor-table-wrap">
          <table className="donor-table">
            <thead>
              <tr>
                <th scope="col">Date</th>
                <th scope="col">Place</th>
                <th scope="col">Volume</th>
                <th scope="col">Outcome</th>
              </tr>
            </thead>
            <tbody>
              {donations.map((d) => (
                <tr key={d.id}>
                  <td>{showDate(d.collectedAt)}</td>
                  <td>{d.place}</td>
                  <td>{d.volumeMl ? `${d.volumeMl} ml` : "—"}</td>
                  <td>
                    <span className="donor-badge">
                      {d.precheckOutcome === "deferred" ? "Deferred" : d.status === "completed" ? "Completed" : "Incomplete"}
                    </span>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
         </div>
        )}
      </section>
    </>
  );
}