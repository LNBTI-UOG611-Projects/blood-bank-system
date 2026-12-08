import { useCallback, useMemo, useRef, useState } from "react";
import { ToastContext } from "./ToastContext";
import Toast from "../components/Toast";
import "../components/Toast.css";

// Success and info messages close by themselves; errors stay longer so people can read them.
const DURATION = { success: 4000, info: 4500, error: 7000 };

export default function ToastProvider({ children }) {
  const [toasts, setToasts] = useState([]);
  const nextId = useRef(1);

  const dismiss = useCallback((id) => {
    setToasts((list) => list.filter((t) => t.id !== id));
  }, []);

  const show = useCallback(
    (type, title, message) => {
      const id = nextId.current++;
      // Keep at most 3 on screen: the newest replaces the oldest
      setToasts((list) => [...list.slice(-2), { id, type, title, message }]);
      setTimeout(() => dismiss(id), DURATION[type]);
    },
    [dismiss]
  );

  const toast = useMemo(
    () => ({
      success: (title, message) => show("success", title, message),
      error: (title, message) => show("error", title, message),
      info: (title, message) => show("info", title, message),
    }),
    [show]
  );

  return (
    <ToastContext.Provider value={toast}>
      {children}
      <div className="toasts" aria-label="Notifications">
        {toasts.map((t) => (
          <Toast key={t.id} {...t} onClose={() => dismiss(t.id)} />
        ))}
      </div>
    </ToastContext.Provider>
  );
}
