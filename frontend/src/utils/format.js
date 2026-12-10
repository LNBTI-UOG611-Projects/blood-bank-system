// Dates come from the API in UTC; people read them in Sri Lankan time (PRD §5.1 rule 4).
const DATE_TIME = new Intl.DateTimeFormat("en-GB", {
  timeZone: "Asia/Colombo",
  day: "2-digit",
  month: "short",
  year: "numeric",
  hour: "2-digit",
  minute: "2-digit",
});

const DATE = new Intl.DateTimeFormat("en-GB", {
  timeZone: "Asia/Colombo",
  day: "2-digit",
  month: "short",
  year: "numeric",
});

/** "2026-12-10T01:36:00Z" → "10 Dec 2026, 07:06" */
export function formatDateTime(iso) {
  return iso ? DATE_TIME.format(new Date(iso)) : "—";
}

/** "2026-12-10T01:36:00Z" → "10 Dec 2026" */
export function formatDate(iso) {
  return iso ? DATE.format(new Date(iso)) : "—";
}
