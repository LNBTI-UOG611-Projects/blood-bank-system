import { initials } from "./initials";
import "./ui.css";

/** Profile picture, or the person's initials when there is none. size: sm | md | lg */
export default function Avatar({ name, src, size = "md" }) {
  return (
    <span className={`avatar avatar--${size}`} aria-hidden="true">
      {src ? <img src={src} alt="" /> : initials(name)}
    </span>
  );
}
