import { createContext } from "react";

// Shared "who is logged in" data. Filled by <AuthProvider>, read with useAuth().
export const AuthContext = createContext(null);
