import { useEffect, useState } from "react";

const reduceMotion = () =>
  typeof window !== "undefined" && window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;

/** Numbers roll up from 0 when they first appear. Text values ("02 Dec") are shown as they are. */
export default function useCountUp(value, duration = 700) {
  const animate = typeof value === "number" && Number.isFinite(value) && !reduceMotion();
  const [shown, setShown] = useState(animate ? 0 : value);

  useEffect(() => {
    if (!animate) return undefined;
    let frame;
    const start = performance.now();
    const step = (now) => {
      const t = Math.min((now - start) / duration, 1);
      setShown(Math.round(value * (1 - (1 - t) ** 3))); // ease-out
      if (t < 1) frame = requestAnimationFrame(step);
    };
    frame = requestAnimationFrame(step);
    return () => cancelAnimationFrame(frame);
  }, [animate, value, duration]);

  return animate ? shown : value;
}
