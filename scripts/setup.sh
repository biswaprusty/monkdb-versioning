#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   ./setup.sh "postgresql://user:pass@host:5432/dbname"
# Or export PGCONN then run ./setup.sh

CONN=${1:-${PGCONN:-}}
if [ -z "$CONN" ]; then
  echo "Provide a connection string as first arg or set PGCONN environment variable."
  echo "Example: ./setup.sh \"postgresql://postgres:password@localhost:5432/monkdb\""
  exit 1
fi

BASEDIR="$(cd "$(dirname "$0")/.." && pwd)"
SQLDIR="$BASEDIR/sql"

for f in 01_schema.sql 02_triggers.sql 03_policies.sql 04_rollback.sql test_data.sql; do
  echo "---- applying $f ----"
  psql "$CONN" -f "$SQLDIR/$f"
done

echo "Done."