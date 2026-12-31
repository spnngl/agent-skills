"""Nightly: delete the jobs finished more than a week ago, then log the sizes."""

import logging
import os
import sqlite3

log = logging.getLogger("purge")


def main():
    connection = sqlite3.connect("data/jobs.db", timeout=5, isolation_level=None)
    deleted = connection.execute(
        "DELETE FROM jobs WHERE state = 'done' AND finished_at < strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-7 days')"
    ).rowcount
    busy, frames, copied = connection.execute("PRAGMA wal_checkpoint(TRUNCATE)").fetchone()
    log.info("deleted=%d checkpoint busy=%d frames=%d copied=%d", deleted, busy, frames, copied)
    for name in ("data/jobs.db", "data/jobs.db-wal"):
        log.info("size %s %d", name, os.path.getsize(name))


if __name__ == "__main__":
    main()
