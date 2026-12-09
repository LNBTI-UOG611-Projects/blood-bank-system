import { useId, useState } from "react";
import Icon from "./Icon";
import "./FormField.css";
import "./PasswordInput.css";

/**
 * Password field with an eye button to show / hide the password,
 * and a warning when Caps Lock is on (a common reason for "wrong password").
 */
export default function PasswordInput({ label = "Password", error, hint, ...inputProps }) {
  const id = useId();
  const messageId = `${id}-msg`;
  const capsId = `${id}-caps`;
  const [visible, setVisible] = useState(false);
  const [capsLock, setCapsLock] = useState(false);

  const checkCapsLock = (e) => setCapsLock(e.getModifierState?.("CapsLock") ?? false);

  const describedBy = [error || hint ? messageId : null, capsLock ? capsId : null].filter(Boolean).join(" ");

  return (
    <div className="field">
      <label htmlFor={id} className="field__label">
        {label}
      </label>

      <div className="password field__wrap">
        <Icon name="lock" className="field__icon" />
        <input
          id={id}
          type={visible ? "text" : "password"}
          className={`field__control field__control--icon password__input${error ? " field__control--error" : ""}`}
          aria-invalid={error ? "true" : undefined}
          aria-describedby={describedBy || undefined}
          onKeyUp={checkCapsLock}
          onKeyDown={checkCapsLock}
          onBlur={() => setCapsLock(false)}
          {...inputProps}
        />
        <button
          type="button"
          className="password__toggle"
          onClick={() => setVisible((v) => !v)}
          aria-pressed={visible}
          aria-controls={id}
          aria-label={visible ? "Hide password" : "Show password"}
          title={visible ? "Hide password" : "Show password"}
        >
          <Icon name={visible ? "eye-off" : "eye"} />
        </button>
      </div>

      {capsLock && (
        <p id={capsId} className="password__caps" role="status">
          <Icon name="arrow-up" /> Caps Lock is on
        </p>
      )}

      {(error || hint) && (
        <p id={messageId} className={error ? "field__error" : "field__hint"}>
          {error || hint}
        </p>
      )}
    </div>
  );
}
