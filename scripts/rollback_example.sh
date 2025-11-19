#!/usr/bin/env bash
set -euo pipefail

CONN=${1:-${PGCONN:-}}
TABLE=${2:-items}
ROWID=${3:-}
VERSION=${4:-}

if [ -z "$CONN" ]; then
  echo "Usage: $0 <conn_string> <table> <rowid> <version>"
  exit 1
fi
if [ -z "$ROWID" ] || [ -z "$VERSION" ]; then
  echo "Provide row id and version. Example: $0 \"postgresql://user:pass@host:5432/db\" items 1 2"
  exit 1
fi

psql "$CONN" -c "SELECT public.rollback_to_version('$TABLE', $ROWID, $VERSION);"
