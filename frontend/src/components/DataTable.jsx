import {
  Box, Paper, Stack, Table, TableBody, TableCell, TableContainer, TableHead, TableRow, Typography, useMediaQuery,
} from '@mui/material'
import { useTheme } from '@mui/material/styles'

/**
 * Accessible table that becomes labelled cards on mobile (EXPERIENCE.md
 * Accessibility Floor). columns: [{ key, label, render?(row) }]
 */
export default function DataTable({ columns, rows, empty = 'No records for this account or institution yet.', caption, rowKey = 'id' }) {
  const theme = useTheme()
  const mobile = useMediaQuery(theme.breakpoints.down('sm'))
  const cell = (c, r) => (c.render ? c.render(r) : r[c.key] ?? '—')

  if (!rows?.length) {
    return (
      <Paper sx={{ p: 6, textAlign: 'center' }}>
        <Typography color="text.secondary">{empty}</Typography>
      </Paper>
    )
  }

  if (mobile) {
    return (
      <Stack spacing={2} component="ul" sx={{ listStyle: 'none', p: 0, m: 0 }} aria-label={caption}>
        {rows.map((r) => (
          <Paper component="li" key={r[rowKey]} sx={{ p: 3 }}>
            {columns.map((c) => (
              <Box key={c.key} sx={{ display: 'flex', justifyContent: 'space-between', gap: 2, py: 0.5 }}>
                <Typography variant="caption" color="text.secondary">{c.label}</Typography>
                <Box sx={{ textAlign: 'right' }}>{cell(c, r)}</Box>
              </Box>
            ))}
          </Paper>
        ))}
      </Stack>
    )
  }

  return (
    <TableContainer component={Paper} sx={{ borderRadius: 3 }}>
      <Table size="small">
        {caption && <caption style={{ captionSide: 'top', textAlign: 'left', padding: 12 }}>{caption}</caption>}
        <TableHead>
          <TableRow>
            {columns.map((c) => <TableCell key={c.key} scope="col">{c.label}</TableCell>)}
          </TableRow>
        </TableHead>
        <TableBody>
          {rows.map((r) => (
            <TableRow key={r[rowKey]} hover>
              {columns.map((c) => <TableCell key={c.key}>{cell(c, r)}</TableCell>)}
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </TableContainer>
  )
}
