import { useContext } from "react";
import { AuthContext } from "../context/AuthContext";

/** Read the logged-in user and the login / register / logout actions from any component. */
export default function useAuth() {
  const auth = useContext(AuthContext);
  if (!auth) throw new Error("useAuth must be used inside <AuthProvider>");
  return auth;
}
