"""Apply the migrations a database does not have yet, in order: python3 migrate.py [database]"""

import sqlite3
import sys
from pathlib import Path


def migrate(path):
    connection = sqlite3.connect(path)
    done = connection.execute("PRAGMA user_version").fetchone()[0]
    for file in sorted((Path(__file__).parent / "migrations").glob("*.sql")):
        version = int(file.name.split("_")[0])
        if version > done:
            connection.executescript(f"BEGIN; {file.read_text()}; PRAGMA user_version = {version}; COMMIT;")
            print("applied", file.name)
    connection.close()


if __name__ == "__main__":
    migrate(sys.argv[1] if len(sys.argv) > 1 else "catalog.db")
