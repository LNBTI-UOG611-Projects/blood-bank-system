import { Skeleton, Stack } from '@mui/material'

export default function Loading() {
  return (
    <Stack spacing={2} aria-busy="true" aria-label="Loading">
      <Skeleton variant="rounded" height={32} width="40%" />
      <Skeleton variant="rounded" height={160} />
    </Stack>
  )
}
