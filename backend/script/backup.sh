#!/usr/bin/env bash
# FR-44: back up the synthetic data (public schema only — Supabase's own
# schemas are managed by Supabase).
#
# Usage: script/backup.sh [output-file]
# Reads SUPABASE_DATABASE_URL from backend/.env, or BACKUP_DATABASE_URL if set.
# pg_dump must be the same major version as the server or newer.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] && set -a && . ./.env && set +a
SRC="${BACKUP_DATABASE_URL:-${SUPABASE_DATABASE_URL:?set SUPABASE_DATABASE_URL in backend/.env}}"
OUT="${1:-tmp/backups/bbms-$(date -u +%Y%m%dT%H%M%SZ).dump}"
mkdir -p "$(dirname "$OUT")"
pg_dump "$SRC" --format=custom --schema=public --no-owner --no-privileges --file="$OUT"
echo "Backup written to $OUT"
