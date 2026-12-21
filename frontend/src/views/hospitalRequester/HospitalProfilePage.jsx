import { useEffect, useState } from "react";
import { getRequesterProfile } from "../../services/profile.service";
import "./HospitalProfilePage.css";

function ProfileField({ label, value }) {
  return (
    <div className="hospital-profile-field">
      <dt>{label}</dt>
      <dd>{value}</dd>
    </div>
  );
}

export default function HospitalProfilePage() {
  const [profile, setProfile] = useState(null);
  const [state, setState] = useState("loading");
  const [error, setError] = useState("");

  useEffect(() => {
    let active = true;

    getRequesterProfile()
      .then((data) => {
        if (!active) return;
        setProfile(data);
        setState("ready");
      })
      .catch(() => {
        if (!active) return;
        setError("Profile information could not be loaded.");
        setState("error");
      });

    return () => {
      active = false;
    };
  }, []);

  return (
    <main className="hospital-profile-page">
      <header className="hospital-profile-page__header">
        <h1>Hospital profile</h1>
        <p>Read-only hospital and requester account information.</p>
      </header>

      {state === "loading" && (
        <p className="hospital-profile-page__state" role="status">
          Loading profile…
        </p>
      )}

      {state === "error" && (
        <p
          className="hospital-profile-page__state hospital-profile-page__state--error"
          role="alert"
        >
          {error}
        </p>
      )}

      {state === "ready" && <div className="hospital-profile-page__content">
        <section className="hospital-profile-card" aria-labelledby="hospital-details-title">
          <h2 id="hospital-details-title">Hospital details</h2>
          <dl className="hospital-profile-grid">
            <ProfileField label="Hospital name" value={profile.hospital.name} />
            <ProfileField label="District" value={profile.hospital.district} />
            <ProfileField label="Phone" value={profile.hospital.phone} />
            <ProfileField
              label="Assigned blood banks"
              value={profile.assignedBanks.map((bank) => bank.name).join(", ") || "None assigned"}
            />
          </dl>
        </section>

        <section className="hospital-profile-card" aria-labelledby="requester-account-title">
          <h2 id="requester-account-title">Requester account</h2>
          <dl className="hospital-profile-list">
            <ProfileField label="Name" value={profile.requester.name} />
            <ProfileField label="Email" value={profile.requester.email} />
            <ProfileField label="Role" value={profile.requester.role} />
            <ProfileField label="Status" value={profile.requester.status} />
          </dl>

          <p className="hospital-profile-card__notice">
            Hospital master data and account permissions are managed by an
            administrator and cannot be edited from this page.
          </p>
        </section>
      </div>}
    </main>
  );
}
