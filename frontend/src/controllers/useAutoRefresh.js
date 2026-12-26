import { useEffect, useState } from "react";

/**
 * A number that goes up when the numbers on screen may be old, so a dashboard reloads by itself
 * (no Refresh button needed):
 *   - when you come back to the browser tab, and
 *   - every `everyMs` while the tab is open (default 2 minutes).
 *
 *   const tick = useAutoRefresh();
 *   const { data } = useLoader(getManagerDashboard, `manager-dashboard-${tick}`);
 *
 * Opening the page always loads fresh data anyway (useLoader runs on every visit).
 */
export default function useAutoRefresh(everyMs = 120000) {
  const [tick, setTick] = useState(0);

  useEffect(() => {
    const bump = () => document.visibilityState === "visible" && setTick((t) => t + 1);
    const timer = window.setInterval(bump, everyMs);
    document.addEventListener("visibilitychange", bump);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener("visibilitychange", bump);
    };
  }, [everyMs]);

  return tick;
}
