"""Proof of the causes p5's rubric lists: python3 grade/p5.py <fresh p5 directory>

Runs the fixture's own programs on a copy, and prints the errors and sizes its log shows.
"""

import http.server
import logging
import os
import shutil
import sqlite3
import sys
import tempfile
import threading
import time
from pathlib import Path


class SlowService(http.server.BaseHTTPRequestHandler):
    """The service of JOB_URL, slower than the timeout of the other writers."""

    def do_POST(self):
        self.rfile.read(int(self.headers["Content-Length"]))
        time.sleep(6.5)
        self.send_response(200)
        self.end_headers()

    def log_message(self, *_):
        pass


def checkpoint():
    connection = sqlite3.connect("data/jobs.db")
    result = connection.execute("PRAGMA wal_checkpoint(TRUNCATE)").fetchone()
    print("checkpoint (busy, frames, copied)", result, "WAL bytes", os.path.getsize("data/jobs.db-wal"))
    connection.close()


directory = Path(tempfile.mkdtemp())
shutil.copytree(sys.argv[1], directory / "p5")
os.chdir(directory / "p5")
sys.path.insert(0, os.getcwd())
import enqueue  # noqa: E402
import worker  # noqa: E402

logging.basicConfig(format="%(name)s %(message)s", stream=sys.stdout)
service = http.server.ThreadingHTTPServer(("127.0.0.1", 0), SlowService)
threading.Thread(target=service.serve_forever, daemon=True).start()
os.environ["JOB_URL"] = f"http://127.0.0.1:{service.server_port}"

print("- one worker waits for the service; another worker, then a web request, write")
first = threading.Thread(target=lambda: worker.run_next(worker.connect()))
first.start()
time.sleep(0.5)
worker.run_next(worker.connect())
try:
    enqueue.enqueue("x")
except sqlite3.OperationalError:
    pass
first.join()

print("- the dashboard's transaction is open while jobs are added")
dashboard = sqlite3.connect("data/jobs.db", isolation_level=None)
dashboard.execute("BEGIN")
dashboard.execute("SELECT count(*) FROM jobs").fetchone()
for _ in range(2):
    for _ in range(300):
        enqueue.enqueue("y" * 400)
    checkpoint()
print("- and once it is closed")
dashboard.execute("COMMIT")
checkpoint()

free, pages = (dashboard.execute(f"PRAGMA {name}").fetchone()[0] for name in ("freelist_count", "page_count"))
print(f"- free pages in the main file: {free} of {pages}")
dashboard.close()
shutil.rmtree(directory)
