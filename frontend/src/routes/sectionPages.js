// Real pages for the dashboard menus: /dashboard/<role slug>/<menu item slug>.
// A menu item without a page here shows "Coming soon".
//
// Teammates: add YOUR role and pages here (one line each). Example:
//   technician: { donations: DonationsPage, "blood-units": BloodUnitsPage },
// The slug is the menu text from utils/roles.js in lower case with dashes ("Blood units" → "blood-units").
import UsersPage from "../views/admin/UsersPage";
import InstitutionsPage from "../views/admin/InstitutionsPage";
import AuditLogPage from "../views/admin/AuditLogPage";
import AdminStats from "../views/admin/AdminStats";
import PlanCampPage from "../views/camp-manager/PlanCampPage";
import UpcomingCampsPage from "../views/donor/UpcomingCampsPage";
import RegistrationsPage from "../views/camp-manager/RegistrationsPage";
import MyDonationsPage from "../views/donor/MyDonationsPage";
import SmsPreferencesPage from "../views/donor/SmsPreferencesPage";
import SponsorsPage from "../views/camp-manager/SponsorsPage";
import CampOutcomesPage from "../views/camp-manager/CampOutcomesPage";
import ProfilePage from "../views/donor/ProfilePage";

export const SECTION_PAGES = {
  admin: {
    users: UsersPage,
    "banks-and-hospitals": InstitutionsPage,
    "audit-log": AuditLogPage,
  },
  camp_manager: {
    "plan-camp": PlanCampPage,
    registrations: RegistrationsPage,
    sponsors: SponsorsPage,
    "camp-outcomes": CampOutcomesPage,
  },
  donor: {
    "upcoming-camps": UpcomingCampsPage,
    "my-donations": MyDonationsPage,
    "sms-preferences": SmsPreferencesPage,
    profile: ProfilePage,
  },
};

// Optional: live numbers on a role's dashboard home (instead of the sample figures in roles.js)
export const HOME_STATS = {
  admin: AdminStats,
};
