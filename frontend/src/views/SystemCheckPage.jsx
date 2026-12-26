import { useEffect, useState } from "react";
import { getHealth } from "../services/health.service";

export default function SystemCheckPage() {
  const [health, setHealth] = useState(null);
  const [error, setError] = useState(null);

  // Runs once when the page loads: ask the API if everything is up
  useEffect(() => {
    getHealth()
      .then(setHealth)
      .catch((err) => setError(err.message));
  }, []);

  return (
    <main style={{ fontFamily: "sans-serif", padding: 24 }}>
      <h1>Blood Bank Management System</h1>
      <h2>System check</h2>

      {error && <p style={{ color: "#b00020" }}>API error: {error}</p>}
      {!health && !error && <p>Checking the API…</p>}

      {health && (
        <ul>
          <li>API: {health.status}</li>
          <li>Database: {health.database}</li>
          <li>Rails {health.rails} · Ruby {health.ruby}</li>
        </ul>
      )}
    </main>
  );
}

