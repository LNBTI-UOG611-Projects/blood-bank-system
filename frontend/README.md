# BBMS frontend — React + Vite

```bash
cp .env.example .env
npm install
npm run dev     # http://localhost:5173 — /api is proxied to Rails on :3000
npm run lint
npm run build
```

Folder conventions (`src/`):

| Folder | Contents |
|---|---|
| `services/` | `api.js` (axios client, error normalisation) and `bbms.service.js` (one function per Rails endpoint) |
| `controllers/` | Hooks: `useAuth`, `useApi` (loading + last-updated), `useMutation` |
| `context/` | `AuthProvider` |
| `routes/` | `AppRoutes` (one area per role) and `ProtectedRoute` |
| `layouts/` | App shell: sidebar (drawer on mobile), navbar |
| `components/` | `DataTable`, `StatusBadge`, `ConfirmDialog`, `FormField`, `ErrorAlert`, … |
| `views/<role>/` | Screens per role; `views/shared/` for screens used by several roles |
| `theme/` | MUI theme built from the DESIGN.md tokens |
| `utils/` | Roles, navigation, vocabularies, Asia/Colombo time formatting |

The UI hides actions a role cannot take, but the Rails API is the authority: every
request is checked for role and institution scope on the server.
