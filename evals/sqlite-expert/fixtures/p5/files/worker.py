"""Runs queued jobs. Three of these processes run at the same time."""

import logging
import os
import sqlite3
import time
import urllib.request

log = logging.getLogger("worker")


def connect():
    connection = sqlite3.connect("data/jobs.db", timeout=5, isolation_level=None)
    connection.execute("PRAGMA journal_mode = WAL")
    return connection


def run_next(connection):
    started = time.monotonic()
    try:
        connection.execute("BEGIN")
        job = connection.execute("SELECT id, payload FROM jobs WHERE state = 'queued' ORDER BY id LIMIT 1").fetchone()
        if job is None:
            connection.execute("COMMIT")
            return False
        connection.execute("UPDATE jobs SET state = 'running' WHERE id = ?", (job[0],))
        urllib.request.urlopen(os.environ["JOB_URL"], data=job[1].encode(), timeout=30).read()
        connection.execute(
            "UPDATE jobs SET state = 'done', finished_at = strftime('%Y-%m-%dT%H:%M:%SZ') WHERE id = ?", (job[0],)
        )
        connection.execute("COMMIT")
        return True
    except sqlite3.OperationalError as error:
        log.error("run_next: %s after %.2fs", error, time.monotonic() - started)
        if connection.in_transaction:
            connection.execute("ROLLBACK")
        return True


if __name__ == "__main__":
    db = connect()
    while True:
        if not run_next(db):
            time.sleep(1)
