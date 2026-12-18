/** 135 → "2 h 15 min", 8 → "8 min" */
export function formatMinutes(minutes) {
  if (minutes === null || minutes === undefined) return "—";
  if (minutes < 60) return `${minutes} min`;
  const h = Math.floor(minutes / 60);
  if (h >= 48) return `${Math.floor(h / 24)} days`;
  const m = minutes % 60;
  return m ? `${h} h ${m} min` : `${h} h`;
}

/** Time from now until an ISO date: "in 2 days", "in 5 h", "in 40 min" */
export function timeUntil(iso) {
  const minutes = Math.round((new Date(iso).getTime() - Date.now()) / 60000);
  if (minutes <= 0) return "now";
  return `in ${formatMinutes(minutes)}`;
}
