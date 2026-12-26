import { Link, useParams } from "react-router-dom";
import DashboardLayout from "../../layouts/DashboardLayout";
import Icon from "../../components/Icon";
import { Avatar, EmptyState, StatCard } from "../../components/ui";
import useAuth from "../../controllers/useAuth";
import { ROLES, toSlug } from "../../utils/roles";
import { HOME_STATS, SECTION_PAGES } from "../../routes/sectionPages";
import ProfilePage from "../account/ProfilePage";
import "./DashboardPage.css";

// "Good morning" etc. in Sri Lankan time
function greeting() {
  const hour = Number(new Intl.DateTimeFormat("en-GB", { hour: "numeric", hour12: false, timeZone: "Asia/Colombo" }).format(new Date()));
  if (hour < 12) return "Good morning";
  if (hour < 17) return "Good afternoon";
  return "Good evening";
}

// "Kasuni Silva" → "Kasuni"; names starting with an initial ("S. Gunawardena", "Dr. R. Fernando") stay whole
function shortName(fullName) {
  const plain = fullName.replace(/^(Dr\.|Mr\.|Ms\.|Mrs\.)\s*/i, "");
  const first = plain.split(" ")[0];
  return first.length <= 2 ? fullName : first;
}

/**
 * One page for every role. It reads the logged-in user's role and shows
 * that role's stats and actions from src/utils/roles.js, or a real page from routes/sectionPages.js.
 */
export default function DashboardPage() {
  const { user } = useAuth();
  const { section } = useParams();
  const role = ROLES[user.role];
  const subtitle = user.institution?.name || role.label;

  // The profile card in the sidebar: the same "My profile" page for every role (P3)
  if (section === "account") {
    return (
      <DashboardLayout title="My profile" subtitle={subtitle}>
        <ProfilePage />
      </DashboardLayout>
    );
  }

  // A menu item other than "Dashboard" was clicked
  if (section) {
    const title = role.menu.find((item) => toSlug(item) === section) || "Page";
    const Page = SECTION_PAGES[user.role]?.[section];
    return (
      <DashboardLayout title={title} subtitle={subtitle}>
        {Page ? (
          <Page />
        ) : (
          <section className="card">
            <EmptyState icon="calendar" title={`${title} is coming soon`}
              text="This screen is designed and will be built in a later sprint." />
          </section>
        )}
      </DashboardLayout>
    );
  }

  const LiveStats = HOME_STATS[user.role];
  const base = `/dashboard/${role.slug}`;

  return (
    <DashboardLayout title={`${role.label} dashboard`} subtitle={subtitle}>
      <section className="dash-hero">
        <Avatar name={user.fullName} src={user.avatar} size="lg" />
        <div className="dash-hero__text">
          <p className="dash-hero__eyebrow">{greeting()}</p>
          <h2>{shortName(user.fullName)}</h2>
          <p>{role.welcome}</p>
        </div>
        <span className="dash-hero__drop" aria-hidden="true">
          <Icon name="droplet" />
        </span>
      </section>

      {LiveStats ? (
        <LiveStats />
      ) : (
        <>
          <ul className="dash-stats">
            {role.stats.map((stat) => (
              <li key={stat.label}>
                <StatCard label={stat.label} value={stat.value} note={stat.note} tone={stat.tone} icon={stat.icon} />
              </li>
            ))}
          </ul>
          <p className="dash-note">Sample figures: each number is replaced by real data when that role's features are built.</p>
        </>
      )}

      <section className="card dash-actions-card">
        <div className="card__head">
          <h3 className="card__title"><Icon name="activity" /> Quick actions</h3>
        </div>
        <ul className="dash-tiles">
          {role.actions.map((action) => {
            const label = typeof action === "object" ? action.label : action;
            const inner = (
              <>
                <span>{label}</span>
                <Icon name="arrow-right" />
              </>
            );
            return (
              <li key={label}>
                {typeof action === "object" ? (
                  <Link to={`${base}/${action.to}`} className="dash-tile">{inner}</Link>
                ) : (
                  <span className="dash-tile is-disabled" title="Coming soon">{inner}</span>
                )}
              </li>
            );
          })}
        </ul>
      </section>
    </DashboardLayout>
  );
}
