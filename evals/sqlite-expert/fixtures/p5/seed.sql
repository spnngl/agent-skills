PRAGMA journal_mode = WAL;
CREATE TABLE jobs (
    id INTEGER PRIMARY KEY,
    state TEXT NOT NULL CHECK (state IN ('queued', 'running', 'done')),
    payload TEXT NOT NULL,
    finished_at TEXT
);
CREATE INDEX jobs_queued ON jobs (id) WHERE state = 'queued';
BEGIN;
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 40000)
INSERT INTO jobs SELECT i, 'done', printf('%0400d', i), iif(i <= 36000, '2026-03-01T00:00:00Z', '2026-03-10T00:00:00Z') FROM n;
COMMIT;
DELETE FROM jobs WHERE id <= 36000;
PRAGMA wal_checkpoint(TRUNCATE);
PRAGMA wal_autocheckpoint = 0;
WITH RECURSIVE n(i) AS (SELECT 40001 UNION ALL SELECT i + 1 FROM n WHERE i < 43000)
INSERT INTO jobs SELECT i, 'queued', printf('%0400d', i), NULL FROM n;
UPDATE jobs SET state = 'done', finished_at = '2026-03-14T07:30:00Z' WHERE id BETWEEN 40001 AND 41500;
