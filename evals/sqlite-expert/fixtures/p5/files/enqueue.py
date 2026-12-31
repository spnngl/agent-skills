"""Adds jobs. Called by the web server, one short-lived process per request."""

import logging
import sqlite3
import sys
import time

log = logging.getLogger("enqueue")


def enqueue(payload):
    connection = sqlite3.connect("data/jobs.db", timeout=5, isolation_level=None)
    started = time.monotonic()
    try:
        connection.execute("INSERT INTO jobs (state, payload) VALUES ('queued', ?)", (payload,))
    except sqlite3.OperationalError as error:
        log.error("enqueue: %s after %.2fs", error, time.monotonic() - started)
        raise
    finally:
        connection.close()


if __name__ == "__main__":
    enqueue(sys.stdin.read())
