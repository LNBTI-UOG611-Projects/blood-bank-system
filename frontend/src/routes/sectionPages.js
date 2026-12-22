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
import RuleSettingsPage from "../views/admin/RuleSettingsPage";
import ManagerStats from "../views/bank-manager/ManagerStats";
import InventoryPage from "../views/bank-manager/InventoryPage";
import RequestsPage from "../views/bank-manager/RequestsPage";
import ReservationsPage from "../views/bank-manager/ReservationsPage";
import BankActivityPage from "../views/bank-manager/BankActivityPage";
import CampSmsPage from "../views/camp-manager/CampSmsPage";

export const SECTION_PAGES = {
  admin: {
    users: UsersPage,
    "banks-and-hospitals": InstitutionsPage,
    "rule-settings": RuleSettingsPage,
    "audit-log": AuditLogPage,
  },
  camp_manager: {
    "plan-camp": PlanCampPage,
    registrations: RegistrationsPage,
    sponsors: SponsorsPage,
    "camp-outcomes": CampOutcomesPage,
    "camp-sms": CampSmsPage,
  },
  donor: {
    "upcoming-camps": UpcomingCampsPage,
    "my-donations": MyDonationsPage,
    "sms-preferences": SmsPreferencesPage,
    profile: ProfilePage,
  },
  bank_manager: {
    inventory: InventoryPage,
    "hospital-requests": RequestsPage,
    reservations: ReservationsPage,
    "bank-activity": BankActivityPage,
  },
};

// Optional: live numbers on a role's dashboard home (instead of the sample figures in roles.js)
export const HOME_STATS = {
  admin: AdminStats,
  bank_manager: ManagerStats,
};