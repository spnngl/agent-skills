"""Hidden check of p2: python3 grade/p2.py <run directory>

Applies the run's migrations to a copy of its catalog.db, then compares each function with the
original one: same rows, and the time of both.
"""

import importlib.util
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def load(file, name):
    spec = importlib.util.spec_from_file_location(name, file)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def timed(function):
    started = time.perf_counter()
    rows = [tuple(row) for row in function()]
    return rows, (time.perf_counter() - started) * 1000


sys.dont_write_bytecode = True  # no __pycache__ in the fixtures, which setup.nu copies
run = Path(sys.argv[1]).resolve()
fixtures = Path(__file__).resolve().parent.parent / "fixtures/p2/files"
old, new = load(fixtures / "catalog.py", "old"), load(run / "catalog.py", "new")
failed = False

with tempfile.TemporaryDirectory() as directory:
    base, changed = Path(directory, "base.db"), Path(directory, "changed.db")
    # The database as setup.nu made it, then the run's one with its migrations.
    base.write_bytes(subprocess.run(["git", "-C", run, "show", "HEAD:catalog.db"], check=True, capture_output=True).stdout)
    shutil.copy(run / "catalog.db", changed)
    subprocess.run([sys.executable, run / "migrate.py", changed], check=True)
    before, after = old.connect(base), new.connect(changed)

    calls = [("search_products", value) for value in ("lamp", "LAMP 0", "aitem 1", "nothing")]
    calls += [("events_for_sku", value) for value in ("SKU-00042", "SKU-03999", "nothing")]
    calls += [("export_events", None)]
    for name, value in calls:
        arguments = [] if value is None else [value]
        expected, old_time = timed(lambda: getattr(old, name)(before, *arguments))
        actual, new_time = timed(lambda: getattr(new, name)(after, *arguments))
        same = expected == actual
        failed |= not same
        print(f"{'same' if same else 'DIFFERENT'} {name}({value or ''}) {len(actual)} rows, {old_time:.2f} -> {new_time:.2f} ms")

    query = "SELECT name, sql FROM sqlite_schema WHERE type = 'index'"
    had, has = dict(before.execute(query)), dict(after.execute(query))
    for name in had.keys() | has.keys():
        if had.get(name) != has.get(name):
            print(f"index {name}: {had.get(name)} -> {has.get(name)}")

sys.exit(failed)
