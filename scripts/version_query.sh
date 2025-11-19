#!/usr/bin/env bash
set -euo pipefail

CONN=${1:-${PGCONN:-}}
TABLE=${2:-items}
ROWID=${3:-}

if [ -z "$CONN" ]; then
  echo "Usage: $0 <conn_string> <table> <rowid>"
  exit 1
fi
if [ -z "$ROWID" ]; then
  echo "Provide row id. Example: $0 \"postgresql://user:pass@host:5432/db\" items 1"
  exit 1
fi

psql "$CONN" -c "SELECT history_id, operation, version, changed_by, changed_at, data_old, data_new FROM public.data_versions WHERE table_name = '$TABLE' AND row_id = $ROWID ORDER BY version DESC;"
