# SQLite through Diesel

Checked with Diesel 2.4.1 and `diesel_migrations` 2.4.0. After an update, check again what you rely on.

## Migrations

Diesel runs each migration in a transaction, so `PRAGMA foreign_keys = OFF` in `up.sql` does nothing. A parent table rebuilt that way loses its `ON DELETE CASCADE` children, and the migration reports success. Diesel also drops the rows of `PRAGMA foreign_key_check` in `up.sql`: a broken migration is committed.

To rebuild a table, take the script of [`rebuild.md`](rebuild.md), guards included, and choose who turns foreign keys off:

- **The application runs the migrations** (`run_pending_migrations`): turn them off in the function that opens the connection. `up.sql` holds the script without its two pragmas, `BEGIN`, and `COMMIT`. Under a runner that leaves foreign keys on, such as the Diesel CLI, the guards stop it and no row is lost.

  ```rust
  connection.batch_execute("PRAGMA busy_timeout = 5000; PRAGMA foreign_keys = OFF;")?;
  connection.run_pending_migrations(MIGRATIONS)?;
  connection.batch_execute("PRAGMA foreign_keys = ON;")?;
  ```

- **The Diesel CLI runs them too:** put `run_in_transaction = false` in the `metadata.toml` next to `up.sql`, and the whole script in `up.sql`. After an error, the transaction is still open and foreign keys are off: close that connection.

## Types

- `Integer` is read as `i32`, and a larger value is cut to 32 bits without an error: 5000000000 comes back as 705032704. Use `BigInt` and `i64` for sizes, totals, amounts, and epoch times.
- `STRICT` forbids `BIGINT`, `BOOLEAN`, and `TIMESTAMP`, so `diesel print-schema` writes `Integer` and `Text` for those columns. Keep `BigInt`, `Bool`, and `Timestamp` in `schema.rs` through `patch_file` in `diesel.toml`. `sqlite_integer_primary_key_is_bigint` only covers rowid keys and the foreign keys to them.
- Inserting a batch of structs, a `None` field takes the default of the column, not `NULL`.

## Connections

- `transaction()` is a deferred `BEGIN`. Use `immediate_transaction()` when the closure reads, then writes. Inside another transaction it returns `AlreadyInTransaction`.
- `busy_timeout` is 0 until you set it. `foreign_keys` is on with the `bundled` feature of `libsqlite3-sys`, and off in most other builds. Set both on every connection; with an `r2d2` pool, in `CustomizeConnection::on_acquire`.
- A lock error arrives as `DatabaseErrorKind::Unknown` with the message `database is locked`.
