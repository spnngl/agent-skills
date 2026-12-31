---
name: sqlite-expert
description: "SQLite schema, query, and maintenance workflow. Use when explaining, designing, or migrating SQLite tables, writing or optimizing SQLite queries and indexes, fixing `database is locked`, or backing up, shrinking, or repairing a SQLite file, including through Diesel."
---

# SQLite

## Workflow

1. **Orient.** Read the schema, the code that opens connections, and the migration tool. The application often links another SQLite than the `sqlite3` shell, with other defaults: get `sqlite_version()` and `PRAGMA compile_options` through its driver. If the project depends on `diesel`, read [`references/diesel.md`](references/diesel.md).
   **Done when:** you can name the linked version, the pragmas each connection sets, how migrations run, and whether the file is live.

2. **Work on a copy**, made as in [Files](#files), or on generated data of realistic size. A copy holds real data: keep it on this machine, and delete it at the end.
   **Done when:** the copy passes `PRAGMA integrity_check` and has the row counts the question depends on.

3. **Do the task:**
   - **Explain:** separate what the schema declares from what is enforced, then query the data for rows that already break each rule.
   - **Optimize:** record the rows, the plan, and the time first, through the driver with bound parameters. Then follow [Indexes](#indexes).
   - **Change the schema:** `ALTER TABLE` when the linked version supports the change. Otherwise read [`references/rebuild.md`](references/rebuild.md) before you write the migration.
   - **Maintain:** reproduce the cause on the copy. Give each command with its effect and its [cost](#files), also for one you advise against.
   - **Review:** report each finding as `path:line`, the failure, and the fix.

   **Done when:** a query result, a plan, or a reproduction backs each claim.

4. **Verify.** Run the project's tests, plus:
   - query: same rows in the same order, the new plan, the new time
   - schema: the upgrade from the previous version on populated data, with the row count of every table before and after

   **Done when:** you can quote the output of each check.

## Indexes

For each index you add or start to use, account for the others:

- List the indexes of the table (`PRAGMA index_list`). For each one that no query needs any more, drop it, or write down why it stays. A new index often replaces one with the same columns or a prefix of them.
- State what the new index costs: its size, and the extra work of each write.
- An ordinary index already ends with the rowid: on `(created_at)`, it also serves `ORDER BY created_at, id` when `id` is the `INTEGER PRIMARY KEY`.

## Connections

- `journal_mode = WAL` stays in the file. `foreign_keys`, `busy_timeout`, and `synchronous` belong to a connection: set them each time one opens.
- `database is locked` after 0 s: a transaction read, then wrote. SQLite does not wait there, whatever the timeout; start it with `BEGIN IMMEDIATE`. After the full timeout: another writer holds the lock too long; shorten that transaction.
- A `-wal` file that keeps growing: a read transaction stays open. `PRAGMA wal_checkpoint` then returns `busy` 1, or copies fewer frames than the log holds.
- WAL with `synchronous = NORMAL` can lose the last commits in a power cut. Say so when you propose it.
- Versions 3.7.0 to 3.51.2 can corrupt a WAL database written by several connections, in rare cases. Fixed in 3.51.3, 3.50.7, and 3.44.6.

## Files

- **The `-wal` file holds committed data.** A copy of the main file alone loses it, and so does deleting it.
- **Read a live database** with `sqlite3 -readonly`. Without the flag, one `SELECT` can rewrite the main file: closing the last connection copies the WAL into it. Error 14 with `-readonly` means a WAL database without its `-wal` file: open `file:<path>?immutable=1`, only while nothing writes to it.
- **Copy or back up:** `sqlite3 -readonly live.db "VACUUM INTO 'copy.db'"`, or `.backup copy.db`. Then run `PRAGMA integrity_check` on the copy and compare row counts.
- **`VACUUM`** has two costs, so name both: it needs free disk space of up to twice the file, and it blocks writers while it runs. In WAL mode it writes the whole database to the WAL first. It can renumber the rowids of a table without an `INTEGER PRIMARY KEY`. Measure the gain first: `PRAGMA freelist_count` pages, which new rows would reuse anyway.
- **Run scripts with `sqlite3 -bail`.** Without it, the shell goes on after an error, and the `COMMIT` at the end keeps the half that worked.
- **Repair** a copy, never the only file: `sqlite3 -readonly damaged.db .recover | sqlite3 -bail repaired.db`. Some rows can be lost without an error: compare row counts with a backup.

## Schema

- `STRICT` for new tables. It accepts only `INT`, `INTEGER`, `REAL`, `TEXT`, `BLOB`, and `ANY`.
- `NOT NULL` on every primary key that is not an `INTEGER PRIMARY KEY`: an ordinary table accepts `NULL` there.
- An index on each foreign key column: SQLite makes none, so deleting a parent scans the child table. `sqlite3 -readonly <db> ".lint fkey-indexes"` lists the missing ones.
- One time format per database.
