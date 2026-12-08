import { useContext } from "react";
import { ToastContext } from "../context/ToastContext";

/**
 * Show a pop-up message from any component:
 *   const toast = useToast();
 *   toast.success("Saved", "Your changes were saved.");
 *   toast.error("Could not save", "Check your connection.");
 *   toast.info("Heads up", "...");
 */
export default function useToast() {
  const toast = useContext(ToastContext);
  if (!toast) throw new Error("useToast must be used inside <ToastProvider>");
  return toast;
}
