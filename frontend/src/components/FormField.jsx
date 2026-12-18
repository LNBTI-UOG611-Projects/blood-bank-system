import { useId } from "react";
import Icon from "./Icon";
import "./FormField.css";

/**
 * Label + input (or select) + help/error text, wired up for screen readers.
 * Pass `as="select"` with `options` for a dropdown, `as="textarea"` for several lines,
 * and `icon="mail"` for an icon inside the field.
 * Options can be plain strings ["A+", "B+"] or objects [{ value: "blood_bank", label: "Blood bank" }].
 */
export default function FormField({
  label,
  error,
  hint,
  as = "input",
  options = [],
  placeholder,
  className = "",
  icon,
  ...inputProps
}) {
  const id = useId();
  const messageId = `${id}-msg`;
  const describedBy = error || hint ? messageId : undefined;

  const shared = {
    id,
    className: `field__control${icon ? " field__control--icon" : ""}${error ? " field__control--error" : ""}`,
    "aria-invalid": error ? "true" : undefined,
    "aria-describedby": describedBy,
    ...inputProps,
  };

  return (
    <div className={`field ${className}`}>
      <label htmlFor={id} className="field__label">
        {label}
      </label>

      {as === "select" ? (
        <select {...shared}>
          <option value="">{placeholder || "Select…"}</option>
          {options.map((opt) => {
            const { value, label: text } = typeof opt === "object" ? opt : { value: opt, label: opt };
            return (
              <option key={value} value={value}>
                {text}
              </option>
            );
          })}
        </select>
      ) : as === "textarea" ? (
        <textarea placeholder={placeholder} rows={3} {...shared} />
      ) : (
        <div className="field__wrap">
          {icon && <Icon name={icon} className="field__icon" />}
          <input placeholder={placeholder} {...shared} />
        </div>
      )}

      {(error || hint) && (
        <p id={messageId} className={error ? "field__error" : "field__hint"}>
          {error || hint}
        </p>
      )}
    </div>
  );
}
