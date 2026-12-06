import { createTheme } from '@mui/material/styles'

// Tokens from _bmad-output/planning-artifacts/ux-designs/.../DESIGN.md
export const tokens = {
  primary: '#B61C1C',
  primaryHover: '#941515',
  primarySoft: '#FDEBEB',
  surface: '#FFFFFF',
  canvas: '#F6F6F9',
  border: '#E2E6EB',
  text: '#1F2328',
  muted: '#626875',
  success: '#15803D',
  successSoft: '#DCFCE7',
  warning: '#854D0E',
  warningSoft: '#FEF3C7',
  danger: '#B61C1C',
  dangerSoft: '#FDEBEB',
}

const theme = createTheme({
  palette: {
    primary: { main: tokens.primary, dark: tokens.primaryHover, light: tokens.primarySoft, contrastText: '#fff' },
    error: { main: tokens.danger },
    success: { main: tokens.success },
    warning: { main: tokens.warning },
    background: { default: tokens.canvas, paper: tokens.surface },
    text: { primary: tokens.text, secondary: tokens.muted },
    divider: tokens.border,
  },
  shape: { borderRadius: 8 },
  spacing: 4,
  typography: {
    fontFamily: 'Inter, system-ui, "Segoe UI", Roboto, sans-serif',
    fontSize: 14,
    h1: { fontSize: 24, fontWeight: 700, lineHeight: 1.25 },
    h2: { fontSize: 18, fontWeight: 700, lineHeight: 1.35 },
    h3: { fontSize: 16, fontWeight: 700 },
    body1: { fontSize: 14, lineHeight: 1.5 },
    body2: { fontSize: 14, lineHeight: 1.5 },
    caption: { fontSize: 12, lineHeight: 1.4 },
    button: { fontSize: 12, fontWeight: 600, textTransform: 'none' },
  },
  components: {
    MuiButton: { defaultProps: { disableElevation: true }, styleOverrides: { root: { minHeight: 36 } } },
    MuiPaper: { styleOverrides: { root: { border: `1px solid ${tokens.border}` } }, defaultProps: { elevation: 0 } },
    MuiTextField: { defaultProps: { size: 'small', fullWidth: true } },
    MuiTableCell: { styleOverrides: { head: { fontWeight: 600, fontSize: 12, color: tokens.muted } } },
  },
})

export default theme
