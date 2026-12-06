#!/usr/bin/env bash
# FR-44: restore a backup into a TARGET database, then verify consistency.
#
# Usage: script/restore.sh <dump-file> <target-database-url>
#
# The target's public schema is replaced, so use an empty scratch database
# (e.g. a second Supabase project or a local *_restore_check database) —
# never the team's working database unless you intend to roll it back.
set -euo pipefail
cd "$(dirname "$0")/.."
IN="${1:?usage: script/restore.sh <dump-file> <target-database-url>}"
TARGET="${2:?usage: script/restore.sh <dump-file> <target-database-url>}"
[ -f .env ] && set -a && . ./.env && set +a

if [ "$TARGET" = "${SUPABASE_DATABASE_URL:-}" ] && [ "${CONFIRM_OVERWRITE:-}" != "yes" ]; then
  echo "Target is the team's working database. Re-run with CONFIRM_OVERWRITE=yes to replace it." >&2
  exit 1
fi

psql "$TARGET" -v ON_ERROR_STOP=1 -q -c "DROP SCHEMA IF EXISTS public CASCADE;"
pg_restore --dbname="$TARGET" --no-owner --no-privileges --exit-on-error "$IN"
SUPABASE_DATABASE_URL="$TARGET" bin/rails bbms:verify_restore
