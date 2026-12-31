# Rebuild a table

For a change that `ALTER TABLE` cannot make, such as `STRICT` or a column type. Adding or removing `NOT NULL` and `CHECK` needs no rebuild from SQLite 3.53.0.

Three things go wrong without an error:

- **Child rows disappear.** With foreign keys on, `DROP TABLE` deletes the rows of `ON DELETE CASCADE` children. `PRAGMA foreign_keys` does nothing inside a transaction, and many migration tools open one: turn it off before.
- **The usual check passes.** `PRAGMA foreign_key_check` finds nothing after a cascade, since no broken link is left, and it only returns rows: it stops nothing.
- **Indexes and triggers go with the old table**, and a view that reads the table makes the rename fail.

So the script counts rows and checks foreign keys in a way that fails:

```sql
PRAGMA foreign_keys = OFF;
BEGIN IMMEDIATE;
CREATE TEMP TABLE counts AS SELECT
    (SELECT count(*) FROM parent) AS parent,
    (SELECT count(*) FROM child) AS child;

DROP VIEW parent_view;
CREATE TABLE parent_new (id INTEGER PRIMARY KEY, name TEXT NOT NULL) STRICT;
INSERT INTO parent_new (id, name) SELECT id, name FROM parent;
DROP TABLE parent;
ALTER TABLE parent_new RENAME TO parent;
CREATE INDEX parent_name ON parent (name);
CREATE VIEW parent_view AS SELECT id FROM parent;

CREATE TEMP TABLE guard (n INTEGER CHECK (n = 0));
INSERT INTO guard SELECT count(*) FROM pragma_foreign_key_check;
INSERT INTO guard SELECT parent - (SELECT count(*) FROM parent) FROM counts;
INSERT INTO guard SELECT child - (SELECT count(*) FROM child) FROM counts;
DROP TABLE temp.guard;
DROP TABLE temp.counts;
COMMIT;
PRAGMA foreign_keys = ON;
```

- **Count every table a cascade can reach**, grandchildren included.
- **Before you start,** save the SQL of every index, trigger, and view that names the table: `SELECT type, name, sql FROM sqlite_schema WHERE sql LIKE '%parent%'`. Create them all again.
- **Keep the order**: create, copy, drop, rename. Renaming the old table first makes the children reference the renamed one.
- **On an error, roll back.** In the shell, use `-bail`: without it, the final `COMMIT` still runs. Elsewhere, the transaction stays open and foreign keys stay off: roll back, or close the connection.
- **`AUTOINCREMENT`:** the rebuild forgets the highest id ever used, so deleted ids come back. Before `DROP TABLE`:

  ```sql
  DELETE FROM sqlite_sequence WHERE name = 'parent_new';
  INSERT INTO sqlite_sequence SELECT 'parent_new', seq FROM sqlite_sequence WHERE name = 'parent';
  ```

- **Broken links that are already there** stop the upgrade too. Run `PRAGMA foreign_key_check` on existing databases first, and ask the user what to do with the rows it finds.

**Done when:** the script ran on a populated copy, every count and every index, trigger, and view is still there, and it fails and changes nothing on a copy where you added a child row without a parent.
