import { createContext } from "react";

// Pop-up messages ("toasts"). Filled by <ToastProvider>, used with useToast().
export const ToastContext = createContext(null);
