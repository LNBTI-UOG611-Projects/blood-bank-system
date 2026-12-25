import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
// Global styles first, so page and component CSS can override them
import "./theme/global.css";
import App from "./App.jsx";

createRoot(document.getElementById("root")).render(
  <StrictMode>
    <App />
  </StrictMode>
);
