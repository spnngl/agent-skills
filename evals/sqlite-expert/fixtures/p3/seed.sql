CREATE TABLE __diesel_schema_migrations (
    version VARCHAR(50) PRIMARY KEY NOT NULL,
    run_on TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO __diesel_schema_migrations VALUES ('20260101000000', '2026-01-01 00:00:00');
BEGIN;
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 50)
INSERT INTO projects
SELECT i, printf('user%d', i % 7), printf('Project %d', i), i * 200000000, i % 5 = 0, datetime(1767225600 + i * 86400, 'unixepoch'), NULL
FROM n;
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 400)
INSERT INTO tasks SELECT i, i % 50 + 1, printf('Task %d', i), i % 3 = 0 FROM n;
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 900)
INSERT INTO task_notes SELECT i, i % 400 + 1, printf('Note %d', i) FROM n;
COMMIT;
