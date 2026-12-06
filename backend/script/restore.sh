#!/usr/bin/env bash
# FR-44: restore a synthetic backup, then verify consistency.
# Usage: script/restore.sh <dump-file> [target-db]
set -euo pipefail
IN="${1:?usage: script/restore.sh <dump-file> [target-db]}"
DB="${2:-bbms_restore_check}"
export PGPASSWORD="${DB_PASSWORD:-bbms}"
H="${DB_HOST:-localhost}"; U="${DB_USERNAME:-bbms}"
dropdb -h "$H" -U "$U" --if-exists "$DB"
createdb -h "$H" -U "$U" "$DB"
pg_restore -h "$H" -U "$U" -d "$DB" --no-owner "$IN"
DATABASE_URL="postgres://$U:$PGPASSWORD@$H:${DB_PORT:-5432}/$DB" bin/rails bbms:verify_restore
