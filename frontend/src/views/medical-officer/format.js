const TZ = "Asia/Colombo";
const SHORT = new Intl.DateTimeFormat("en-GB", { day: "2-digit", month: "short", timeZone: TZ });
const SHORT_YEAR = new Intl.DateTimeFormat("en-GB", { day: "2-digit", month: "short", year: "numeric", timeZone: TZ });
const LONG = new Intl.DateTimeFormat("en-GB", { weekday: "short", day: "numeric", month: "short", year: "numeric", timeZone: TZ });
const TIME = new Intl.DateTimeFormat("en-GB", { hour: "2-digit", minute: "2-digit", timeZone: TZ });

/** "22 Nov" (or "22 Nov 2026" with year) */
export function campDate(iso, withYear = false) {
  return (withYear ? SHORT_YEAR : SHORT).format(new Date(iso));
}

/** "Sat, 22 Nov 2026" */
export function campDay(iso) {
  return LONG.format(new Date(iso));
}

/** "09:00–15:00" */
export function campTime(startsAt, endsAt) {
  return `${TIME.format(new Date(startsAt))}–${TIME.format(new Date(endsAt))}`;
}
