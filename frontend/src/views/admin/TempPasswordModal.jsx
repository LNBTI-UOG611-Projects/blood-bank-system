import { useState } from "react";
import Modal from "../../components/Modal";
import Icon from "../../components/Icon";

/**
 * Shows a new temporary password ONCE (ARCHITECTURE §4, interpretation 3).
 * The server never stores it in plain text, so it cannot be shown again.
 */
export default function TempPasswordModal({ title, user, password, onClose }) {
  const [copied, setCopied] = useState(false);

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(password);
      setCopied(true);
    } catch {
      setCopied(false); // clipboard blocked: the person can still select the text
    }
  };

  return (
    <Modal title={title} description={`${user.fullName} · ${user.email}`} onClose={onClose} size="sm">
      <div className="temp-password">
        <p className="temp-password__label">Temporary password</p>
        <div className="temp-password__box">
          <code data-testid="temp-password">{password}</code>
          <button type="button" className="btn btn--ghost btn--sm" onClick={copy}>
            <Icon name={copied ? "check" : "info"} /> {copied ? "Copied" : "Copy"}
          </button>
        </div>
        <p className="alert alert--info">
          <strong>Shown only once.</strong> Give it to the person privately (not in a group chat). After you close this
          window it cannot be shown again — use <em>Reset password</em> to make a new one.
        </p>
      </div>
      <div className="modal-actions">
        <button type="button" className="btn btn--primary" onClick={onClose}>
          Done
        </button>
      </div>
    </Modal>
  );
}
