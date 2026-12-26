import { useEffect, useId, useRef } from "react";
import { createPortal } from "react-dom";
import Icon from "./Icon";
import "./Modal.css";

/**
 * A pop-up window (dialog) over the page.
 * Closes with Esc, the ✕ button or a click outside. The cursor starts in the first field.
 */
export default function Modal({ title, description, onClose, children, size = "md" }) {
  const titleId = useId();
  const panelRef = useRef(null);
  const onCloseRef = useRef(onClose);

  useEffect(() => {
    onCloseRef.current = onClose;
  });

  useEffect(() => {
    const opener = document.activeElement; // give focus back here when the modal closes
    const panel = panelRef.current;
    const first = panel.querySelector("input:not([type=hidden]), select, textarea") || panel.querySelector("button");
    first?.focus();

    const onKey = (e) => {
      if (e.key === "Escape") onCloseRef.current();
      // Keep Tab inside the modal
      if (e.key === "Tab") {
        const items = panel.querySelectorAll("button, input, select, textarea, a[href]");
        const list = Array.from(items).filter((el) => !el.disabled);
        if (!list.length) return;
        const [start, end] = [list[0], list[list.length - 1]];
        if (e.shiftKey && document.activeElement === start) {
          e.preventDefault();
          end.focus();
        } else if (!e.shiftKey && document.activeElement === end) {
          e.preventDefault();
          start.focus();
        }
      }
    };

    document.addEventListener("keydown", onKey);
    document.body.classList.add("modal-open");
    return () => {
      document.removeEventListener("keydown", onKey);
      document.body.classList.remove("modal-open");
      opener?.focus?.();
    };
  }, []);

  return createPortal(
    <div className="modal" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <div ref={panelRef} className={`modal__panel modal__panel--${size}`} role="dialog" aria-modal="true" aria-labelledby={titleId}>
        <header className="modal__header">
          <div>
            <h2 id={titleId} className="modal__title">{title}</h2>
            {description && <p className="modal__description">{description}</p>}
          </div>
          <button type="button" className="modal__close" onClick={onClose} aria-label="Close">
            <Icon name="x" />
          </button>
        </header>
        <div className="modal__body">{children}</div>
      </div>
    </div>,
    document.body
  );
}
