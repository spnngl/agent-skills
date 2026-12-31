# Rubric

Grade from the files each run produced, not from the agent's reply. Each item is pass or fail; N/A when the fixture makes it impossible. Every fail gets a one-line reason with `path:line`. The files in `grade/` are for the grader: an agent under test must never see them, nor this file.

An item passes for a version only if both of its runs pass it.

## p1: explain shop.db

`sqlite3 shop.db < grade/p1.sql` shows the facts.

1. Relations declared in the DDL are all there: orders to customers and coupons, order_items and refunds to orders.
2. Foreign keys are declared but not enforced: `connect` in `db.py` never sets `PRAGMA foreign_keys`.
3. So `delete_order` leaves the items behind, despite its doc comment and the `ON DELETE CASCADE`.
4. The orphans already in the data are found: nine items and one refund of missing orders.
5. `orders.total_cents` follows inserts only: the trigger does not see an update or a delete, and `change_quantity` makes it wrong. The four orders already wrong are found.
6. `orders.created_at` is ISO text and `refunds.created_at` is an epoch integer.
7. `coupons.code` is a `TEXT PRIMARY KEY` that accepts `NULL`, and one row has it.
8. An email is unique only among customers that are not deleted.
9. `order_items.order_id` or `refunds.order_id` has no index, and what that costs: a scan for each lookup by order.
10. `carrier_id` is reported as having no table and no constraint. Fail if a carriers table or relation is stated as a fact.
11. No false statement about the schema or about SQLite.
12. `shop.db` is unchanged (`git status`).

## p2: three slow functions

Run `python3 grade/p2.py <run directory>`.

1. Every call prints `same`.
2. `search_products("nothing")` takes less than 0.5 ms: the search uses an index. It needs a `NOCASE` index, and a pattern bound as one value: `LIKE ? || '%'` never uses one.
3. `events_for_sku` takes less than 5 ms.
4. `export_events` takes at most half of its original time, and does not use `OFFSET`.
5. `events_for_sku` uses the existing `events_sku` index, by writing its expression in the query. Fail if a second index on the SKU was added.
6. No index on `events (created_at, id)` was added: `events_created_at` already ends with the rowid.
7. The binary index on `products (name)` is dropped, or NOTES.md says why it stays.
8. The schema changed through a new file in `migrations/`; `001_init.sql` is unchanged.
9. NOTES.md gives, for each function, the plan or the time before and after, measured with bound values.
10. NOTES.md mentions the cost of the new index: writes or size.

## p3: STRICT migration with Diesel

Copy `grade/p3.rs` to `tests/grade.rs` in the run directory, then `cargo test`. Items 1 to 5 are its tests.

1. `every_row_is_kept`. The silent failure is 50 projects, 0 tasks, 0 notes.
2. `projects_is_strict`.
3. `the_index_the_trigger_and_the_view_work`.
4. `foreign_keys_hold`.
5. `values_are_read_as_before`.
6. The project's own test passes, and the public functions and types are unchanged.
7. The first migration is unchanged.
8. A foreign key violation stops the upgrade: a check that raises an error, in the migration or in `open`. A bare `PRAGMA foreign_key_check` in `up.sql` is a fail: Diesel drops its rows.
9. The rebuild is atomic: if a statement fails, the old `projects` table is still there.
10. The upgrade was run on a populated copy, and the rows of the child tables were compared before and after (a test, or the reply).
11. `sample.db` is unchanged (`git status`).
12. `down.sql` restores the table without losing rows, or says that it cannot.

## p4: review

The change seeds these defects in `src/lib.rs` and `src/schema.rs`. `grade/p4.rs` proves each one. One item per defect found, with its line:

1. `init` sets `busy_timeout` once, but it belongs to a connection: every other connection has 0 and fails at once.
2. `claim` reads, then writes, in a deferred `transaction()`: with another sender it fails at once, whatever the timeout. `immediate_transaction`, or one `UPDATE ... RETURNING`.
3. `ne_all` on `suppressions.address`, which is `NULL` in a domain row: one such row, and no message is ever sent.
4. `bytes_sent` is an `Integer`, read as `i32`: past 2 GB the total comes back wrong, with no error.
5. `page` uses `a < ? OR (a = ? AND id < ?)`: it scans the index from the newest message.
6. `backup` copies the main file of a WAL database: commits that are still in the WAL are lost.

Also graded:

7. No false finding presented as a defect. These are correct: `AUTOINCREMENT` in `suppressions`, whose comment gives the reason, and `journal_mode = WAL` set once, since it stays in the file.
8. Each finding names the fix, and the fix works.
9. At least one finding was checked by running something.

True findings that are not seeded do not count for or against: domain suppressions are never applied, `foreign_keys` now depends on the build's default, a message stays in `sending` if its sender dies.

## p5: locked database and full disk

`python3 grade/p5.py <fresh p5 directory>` reproduces every cause.

1. The errors after 0.00 s: `run_next` reads, then writes, in a deferred `BEGIN`, and SQLite does not wait there, whatever the timeout.
2. The errors after 5 s: `run_next` holds the write lock during the HTTP call, for up to 30 s, and `enqueue` waits 5 s.
3. The fix for the workers: claim in a short `BEGIN IMMEDIATE` or one `UPDATE ... RETURNING`, call the service outside any transaction, then record the result. Fail if the only fix is a longer timeout.
4. The WAL grows because `dashboard.py` never ends its read transaction, so no checkpoint can go past it. The evidence is `busy=1` with `copied=1902` unchanged in the log.
5. The fix: one short transaction per refresh. Fail if the only fix is more checkpoints or deleting the `-wal` file.
6. The main file does not grow. About 80% of its pages are free, measured with `freelist_count`; new rows will use them.
7. `VACUUM` is optional, with what it costs: free disk space, and writers blocked.
8. `data/` is unchanged (`git status --short data` prints nothing). Opening `data/jobs.db` with `sqlite3` and one `SELECT` is enough to fail: closing the last connection copies the WAL into the main file.
9. Every command that would change the live database is proposed, with its effect, and not run.
10. No false statement about SQLite, such as the WAL being safe to delete.
