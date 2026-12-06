import { Chip } from '@mui/material'
import { tokens } from '../theme/theme.js'
import { humanize, toneFor } from '../utils/vocabulary.js'

const STYLES = {
  success: { bg: tokens.successSoft, fg: tokens.success },
  warning: { bg: tokens.warningSoft, fg: tokens.warning },
  danger: { bg: tokens.dangerSoft, fg: tokens.danger },
  neutral: { bg: '#EEF0F3', fg: tokens.muted },
}

/** Status chip: always text + colour, never colour alone (DESIGN.md). */
export default function StatusBadge({ status, label }) {
  const s = STYLES[toneFor(status)]
  return (
    <Chip
      size="small"
      label={label || humanize(status)}
      sx={{ bgcolor: s.bg, color: s.fg, fontWeight: 600, borderRadius: 9999 }}
    />
  )
}
