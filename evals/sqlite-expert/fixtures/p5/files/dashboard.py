"""Serves the dashboard numbers. One process, started at boot."""

import sqlite3
import time


def main():
    connection = sqlite3.connect("data/jobs.db", timeout=5, isolation_level=None)
    connection.execute("BEGIN")
    while True:
        counts = dict(connection.execute("SELECT state, count(*) FROM jobs GROUP BY state"))
        with open("/run/jobs/dashboard.txt", "w") as file:
            file.write(repr(counts))
        time.sleep(10)


if __name__ == "__main__":
    main()
