# Limitations & Future Improvements

1. **Storage**: Storing full JSON snapshots grows quickly. Consider storing diffs for large rows or compressing history.
2. **Performance**: Triggers add write overhead — benchmark on your workload.
3. **Schema drift**: If table schema changes, json_populate_record may fail on rollback. Maintain migration compatibility.
4. **Security**: `current_user` is stored in changed_by — ensure your roles map to application users or pass an application username.
5. **Atomicity**: This design is per-row but relies on trigger behavior — ensure transactions are well-tested.
6. **Rollback safety**: The rollback function provided is intentionally simple. For production: validate data, back up before replacing rows, and support partial rollbacks.
7. **Access control**: Consider encrypting or restricting access to history for sensitive columns.
