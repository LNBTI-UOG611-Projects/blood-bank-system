import "./HospitalProfilePage.css";

const PROFILE = {
  hospitalName: "Colombo South Teaching Hospital",
  district: "Colombo",
  phone: "011 000 0000",
  address: "Kalubowila, Dehiwala",
  assignedBank: "National Blood Centre, Narahenpita",
  requesterName: "Naduni Perera",
  email: "naduni.requester@example.test",
  role: "Hospital Requester",
  status: "Active",
};

function ProfileField({ label, value }) {
  return (
    <div className="hospital-profile-field">
      <dt>{label}</dt>
      <dd>{value}</dd>
    </div>
  );
}

export default function HospitalProfilePage() {
  return (
    <main className="hospital-profile-page">
      <header className="hospital-profile-page__header">
        <h1>Hospital profile</h1>
        <p>Read-only hospital and requester account information.</p>
      </header>

      <div className="hospital-profile-page__content">
        <section className="hospital-profile-card" aria-labelledby="hospital-details-title">
          <h2 id="hospital-details-title">Hospital details</h2>
          <dl className="hospital-profile-grid">
            <ProfileField label="Hospital name" value={PROFILE.hospitalName} />
            <ProfileField label="District" value={PROFILE.district} />
            <ProfileField label="Phone" value={PROFILE.phone} />
            <ProfileField label="Address" value={PROFILE.address} />
            <ProfileField label="Assigned blood bank" value={PROFILE.assignedBank} />
          </dl>
        </section>

        <section className="hospital-profile-card" aria-labelledby="requester-account-title">
          <h2 id="requester-account-title">Requester account</h2>
          <dl className="hospital-profile-list">
            <ProfileField label="Name" value={PROFILE.requesterName} />
            <ProfileField label="Email" value={PROFILE.email} />
            <ProfileField label="Role" value={PROFILE.role} />
            <ProfileField label="Status" value={PROFILE.status} />
          </dl>

          <p className="hospital-profile-card__notice">
            Hospital master data and account permissions are managed by an
            administrator and cannot be edited from this page.
          </p>
        </section>
      </div>
    </main>
  );
}
