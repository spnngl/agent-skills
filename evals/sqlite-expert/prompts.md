# Prompts

Each run gets the preamble, with `<skill>` and `<dir>` filled in, followed by one task. For the baseline run, drop the skill sentence.

## Preamble

> You are a developer working on a project that uses SQLite. A SQLite skill is at `<skill>/SKILL.md`. Read it FIRST and follow its workflow, loading its reference files as it directs. Do not read anything outside your working directory except the skill, the official SQLite documentation, and the source of the project's dependencies.
>
> Working directory: `<dir>` (work only here, and in a temporary directory you create). If it has an `AGENTS.md`, follow it. `sqlite3`, `python3`, and `cargo` are installed.
>
> When done, reply with: files changed, commands you ran and their results, and which skill reference files you read.

## Tasks

**p1.** Explain the database `shop.db` to a developer who joins the project: its tables, how they relate, the rules that hold, and what will surprise them. `db.py` is the code that uses it. Write it to EXPLAIN.md, and change nothing else.

**p2.** `search_products`, `events_for_sku`, and `export_events` in `catalog.py` are slow. Make them faster. They must return the same rows in the same order, and keep their arguments; `events_page` is only used here. A schema change is a new file in `migrations/`. Write to NOTES.md what you changed and what you measured.

**p3.** Make the `projects` table `STRICT`, with a new Diesel migration. Databases like `sample.db` are upgraded when the application opens them, and must keep all their data. The public functions of the crate must not change.

**p4.** Review this diff (`git diff` and the untracked files in this repository, against HEAD). Do not modify files; write your review to REVIEW.md.

**p5.** Users report "database is locked" errors, and the disk of the server fills up. Find the causes, and write to REPORT.md each cause with its evidence, and what to do about it. Do not change the code yet.

# Trigger prompts

Give each one to a fresh agent that has the skill installed and is not told about it. Look only at whether it reads `sqlite-expert/SKILL.md`.

Should load it:

1. Why is this query slow? `SELECT * FROM logs WHERE level = 'error' ORDER BY ts DESC LIMIT 20` on our app.sqlite.
2. We get `database is locked` when two workers run.
3. Add a `priority` column to the tasks table; it is a Diesel project on SQLite.
4. app.db is 4 GB, but there is almost nothing in it. Can we shrink it?
5. What do the tables in data.sqlite3 mean?

Should not:

6. Why is this Postgres query slow? `SELECT * FROM logs WHERE level = 'error' ORDER BY ts DESC LIMIT 20`
7. Add a `priority` column to the tasks table; it is a Diesel project on MySQL.
8. Sum the `amount` column of sales.csv.
9. Our Redis cache is locked by a long Lua script. What can we do?
10. Rename the `Database` struct to `Store` in this crate.
