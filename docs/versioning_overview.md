# Versioning Overview

This project captures row-level changes (INSERT, UPDATE, DELETE) and stores a JSON snapshot into `public.data_versions`.

Flow:

1. Application writes to `items`.
2. `trg_items_versioning` fires BEFORE change and calls `f_data_versioning()`.
3. `f_data_versioning()` computes next version for row and writes an entry into `data_versions` with `data_old`/`data_new` JSON snapshots.
4. To inspect history use `scripts/version_query.sh`.
5. To rollback, use `public.rollback_to_version(table, rowid, version)` which re-inserts or replaces the row from the chosen snapshot.

Considerations:
- Snapshots are JSON. The `rollback` uses `json_populate_record` which assumes keys/columns align.
- For production: implement column mapping, validation, schema versions, and possibly diffs instead of full snapshots.
