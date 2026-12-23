import "./BloodAnimation.css";

/**
 * Decorative animation for the login / register panel:
 * a blood drop that fills with a moving wave and beats like a heart,
 * an ECG (heartbeat) line drawing underneath, and a few small drops floating up.
 * Pure SVG + CSS. Hidden from screen readers. Stops for people who ask for less motion.
 */
export default function BloodAnimation() {
  const drop = "M160 26C160 26 94 104 94 150a66 66 0 0 0 132 0C226 104 160 26 160 26Z";
  return (
    <svg className="blood-anim" viewBox="0 0 320 270" aria-hidden="true" focusable="false">
      <defs>
        <clipPath id="blood-anim-drop">
          <path d={drop} />
        </clipPath>
      </defs>

      {/* small drops floating up in the background */}
      <g className="blood-anim__bubbles">
        <path className="blood-anim__bubble b1" d="M52 200s-9 10-9 16a9 9 0 0 0 18 0c0-6-9-16-9-16Z" />
        <path className="blood-anim__bubble b2" d="M268 190s-7 8-7 13a7 7 0 0 0 14 0c0-5-7-13-7-13Z" />
        <path className="blood-anim__bubble b3" d="M248 90s-5 6-5 9a5 5 0 0 0 10 0c0-3-5-9-5-9Z" />
        <path className="blood-anim__plus" d="M66 78h6v-6h4v6h6v4h-6v6h-4v-6h-6Z" />
      </g>

      {/* the drop: outline + liquid inside, beating gently */}
      <g className="blood-anim__heart">
        <path d={drop} className="blood-anim__glass" />
        <g clipPath="url(#blood-anim-drop)">
          <g className="blood-anim__level">
            <path className="blood-anim__wave back"
              d="M0 118q20-10 40 0t40 0 40 0 40 0 40 0 40 0 40 0 40 0 40 0 40 0 40 0 40 0V300H0Z" />
            <path className="blood-anim__wave front"
              d="M0 124q20-10 40 0t40 0 40 0 40 0 40 0 40 0 40 0 40 0 40 0 40 0 40 0 40 0V300H0Z" />
          </g>
        </g>
        <path d={drop} className="blood-anim__outline" />
        <path className="blood-anim__shine" d="M128 132c2-14 10-30 18-42" />
      </g>

      {/* heartbeat line */}
      <polyline className="blood-anim__ecg"
        points="10,246 104,246 118,246 128,226 140,262 152,214 164,252 174,246 310,246" />
    </svg>
  );
}
