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
import RuleSettingsPage from "../views/admin/RuleSettingsPage";
import ManagerStats from "../views/bank-manager/ManagerStats";
import InventoryPage from "../views/bank-manager/InventoryPage";
import RequestsPage from "../views/bank-manager/RequestsPage";
import ReservationsPage from "../views/bank-manager/ReservationsPage";
import BankActivityPage from "../views/bank-manager/BankActivityPage";
import CallUpCampaignPage from "../views/medical-officer/CallUpCampaignPage";
import CampApprovalsPage from "../views/medical-officer/CampApprovalsPage";
import DonorRecordsPage from "../views/medical-officer/DonorRecordsPage";
import EligibleDonorsPage from "../views/medical-officer/EligibleDonorsPage";
import CampOutcomesPage from "../views/camp-manager/CampOutcomesPage";
import CampSmsPage from "../views/camp-manager/CampSmsPage";
import CampStats from "../views/camp-manager/CampStats";
import PlanCampPage from "../views/camp-manager/PlanCampPage";
import RegistrationsPage from "../views/camp-manager/RegistrationsPage";
import SponsorsPage from "../views/camp-manager/SponsorsPage";
import DonorStats from "../views/donor/DonorStats";
import MyDonationsPage from "../views/donor/MyDonationsPage";
import ProfilePage from "../views/donor/ProfilePage";
import SmsPreferencesPage from "../views/donor/SmsPreferencesPage";
import UpcomingCampsPage from "../views/donor/UpcomingCampsPage";
import OfficerStats from "../views/medical-officer/OfficerStats";
import HospitalDashboardPage from "../views/hospitalRequester/HospitalDashboardPage";
import NewBloodRequestPage from "../views/hospitalRequester/NewBloodRequestPage";
import MyRequestsPage from "../views/hospitalRequester/MyRequestsPage";
import BloodStockPage from "../views/hospitalRequester/BloodStockPage";
import HospitalProfilePage from "../views/hospitalRequester/HospitalProfilePage";
import TechnicianDashboardPage from "../views/technician/TechnicianDashboardPage";
import PrecheckDonationPage from "../views/technician/PrecheckDonationPage";
import BloodUnitsPage from "../views/technician/BloodUnitsPage";
import IssueUnitsPage from "../views/technician/IssueUnitsPage";
import DeferralsPage from "../views/technician/DeferralsPage";
import SponsorDashboardPage from "../views/sponsor/SponsorDashboardPage";
import OfferSponsorshipPage from "../views/sponsor/OfferSponsorshipPage";
import MySponsorshipsPage from "../views/sponsor/MySponsorshipsPage";
import SponsorCampsPage from "../views/sponsor/UpcomingCampsPage";
import SponsorProfilePage from "../views/sponsor/SponsorProfilePage";

export const SECTION_PAGES = {
  admin: {
    users: UsersPage,
    "banks-and-hospitals": InstitutionsPage,
    "rule-settings": RuleSettingsPage,
    "audit-log": AuditLogPage,
  },
  medical_officer: {
    "donor-records": DonorRecordsPage,
    "approve-camps": CampApprovalsPage,
    "call-up-campaigns": CallUpCampaignPage,
    "find-eligible-donors": EligibleDonorsPage,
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
  hospital_requester: {
    "new-request": NewBloodRequestPage,
    "my-requests": MyRequestsPage,
    "blood-stock": BloodStockPage,
    profile: HospitalProfilePage,
  },
  technician: {
    "pre-check-and-donation": PrecheckDonationPage,
    "blood-units": BloodUnitsPage,
    "issue-units": IssueUnitsPage,
    deferrals: DeferralsPage,
  },
  sponsor: {
    "offer-sponsorship": OfferSponsorshipPage,
    "my-sponsorships": MySponsorshipsPage,
    "upcoming-camps": SponsorCampsPage,
    "organisation-profile": SponsorProfilePage,
  },
};

// Optional: live numbers on a role's dashboard home (instead of the sample figures in roles.js)
export const HOME_STATS = {
  admin: AdminStats,
  bank_manager: ManagerStats,
  medical_officer: OfficerStats,
  hospital_requester: HospitalDashboardPage,
  technician: TechnicianDashboardPage,
  sponsor: SponsorDashboardPage,
  donor: DonorStats,
  camp_manager: CampStats,
};
