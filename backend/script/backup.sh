#!/usr/bin/env bash
# FR-44: synthetic backup. Usage: script/backup.sh [output-file]
set -euo pipefail
DB="${DB_NAME:-bbms_development}"
OUT="${1:-tmp/backups/bbms-$(date -u +%Y%m%dT%H%M%SZ).dump}"
mkdir -p "$(dirname "$OUT")"
PGPASSWORD="${DB_PASSWORD:-bbms}" pg_dump -h "${DB_HOST:-localhost}" -U "${DB_USERNAME:-bbms}" -Fc "$DB" -f "$OUT"
echo "Backup written to $OUT"
