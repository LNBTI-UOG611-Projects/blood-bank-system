import { BrowserRouter } from "react-router-dom";
import ToastProvider from "./context/ToastProvider";
import AuthProvider from "./context/AuthProvider";
import AppRoutes from "./routes/AppRoutes";

export default function App() {
  return (
    <BrowserRouter>
      {/* Toasts outside Auth, so login/logout/session messages can use them */}
      <ToastProvider>
        <AuthProvider>
          <AppRoutes />
        </AuthProvider>
      </ToastProvider>
    </BrowserRouter>
  );
}
