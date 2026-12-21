import { useEffect, useMemo, useState } from "react";
import { useNavigate } from "react-router-dom";
import { listPublishedCamps } from "../../services/sponsor.service.js";
import "./sponsor.css";

const dateFormatter = new Intl.DateTimeFormat("en-GB", {
  day: "2-digit",
  month: "short",
  year: "numeric",
  timeZone: "Asia/Colombo",
});

export default function UpcomingCampsPage() {
  const navigate = useNavigate();
  const [camps, setCamps] = useState([]);
  const [district, setDistrict] = useState("all");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    listPublishedCamps()
      .then(setCamps)
      .catch(() => setError("Published camps could not be loaded."))
      .finally(() => setLoading(false));
  }, []);

  const districts = useMemo(
    () => [...new Set(camps.map((camp) => camp.district))].sort(),
    [camps],
  );
  const visibleCamps = district === "all"
    ? camps
    : camps.filter((camp) => camp.district === district);

  return (
    <main className="sponsor-page">
      <header className="sponsor-page__header">
        <div><h1>Camps looking for sponsors</h1><p>Choose a published camp and offer non-monetary support.</p></div>
        <label className="sponsor-filter">District
          <select value={district} onChange={(event) => setDistrict(event.target.value)}>
            <option value="all">All districts</option>
            {districts.map((name) => <option key={name} value={name}>{name}</option>)}
          </select>
        </label>
      </header>

      {!loading && !error && (
        <div className="sponsor-info-banner">
          <strong>{visibleCamps.length} published upcoming camp(s)</strong>
          <span>Only approved, published camp information is shown to sponsors.</span>
        </div>
      )}
      {loading && <p>Loading published camps…</p>}
      {error && <div className="sponsor-alert sponsor-alert--error">{error}</div>}

      <section className="sponsor-camp-grid" aria-label="Published camps">
        {visibleCamps.map((camp) => (
          <article className="sponsor-camp-card" key={camp.id}>
            <div className="sponsor-camp-card__date">
              <strong>{new Date(camp.starts_at).toLocaleDateString("en-GB", { day: "2-digit", timeZone: "Asia/Colombo" })}</strong>
              <span>{new Date(camp.starts_at).toLocaleDateString("en-GB", { month: "short", timeZone: "Asia/Colombo" })}</span>
            </div>
            <div className="sponsor-camp-card__body">
              <h2>{camp.name}</h2>
              <p>{camp.venue} · {camp.district}</p>
              <dl className="sponsor-details">
                <div><dt>Date</dt><dd>{dateFormatter.format(new Date(camp.starts_at))}</dd></div>
                <div><dt>Blood bank</dt><dd>{camp.blood_bank.name}</dd></div>
                {camp.expected_donors != null && <div><dt>Expected attendance</dt><dd>{camp.expected_donors} people</dd></div>}
              </dl>
              <button className="sponsor-button sponsor-button--primary" type="button" onClick={() => navigate(`/sponsor/offer?camp=${camp.id}`)}>Offer support</button>
            </div>
          </article>
        ))}
      </section>
      {!loading && !error && visibleCamps.length === 0 && <p className="sponsor-empty">No published upcoming camps match this filter.</p>}
    </main>
  );
}
