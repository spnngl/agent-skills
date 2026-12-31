#!/usr/bin/env nu
# Create one fresh working directory per task of the sqlite-expert evaluation

const FIXTURES = path self | path dirname | path join fixtures

# Commit everything in a directory as the base of a task
def commit-all [
    dir: path # the repository
]: nothing -> nothing {
    git init --quiet $dir
    git -C $dir add --all
    git -C $dir -c user.name=eval -c user.email=eval@localhost commit --quiet --message base
}

# Copy the content of a fixture directory, hidden files included, into a new directory
def copy-fixture [
    from: path # the fixture directory
    to: path # the directory to create
]: nothing -> nothing {
    mkdir $to
    cp --recursive ...(ls --all --full-paths $from | get name) $to
}

# Run SQL files on a database, in order, stopping at the first error
def run-sql [
    db: path # the database, created when missing
    ...files: path # the SQL files
]: nothing -> nothing {
    for file in $files {
        open --raw $file | sqlite3 -bail $db | ignore
    }
}

# Create <out>/p1 to <out>/p5, each a git repository holding its task's files
@example "Directories for the runs with the skill" { nu evals/sqlite-expert/setup.nu /tmp/runs/new }
def main [
    out: path # where to create the task directories; must not exist
]: nothing -> nothing {
    if ($out | path exists) {
        error make {
            msg: $"($out) already exists"
            labels: [{text: "choose a new directory" span: (metadata $out).span}]
        }
    }
    for task in [p1 p2 p3 p5] {
        copy-fixture ($FIXTURES | path join $task files) ($out | path join $task)
    }

    run-sql ($out | path join p1 shop.db) ($FIXTURES | path join p1 schema.sql) ($FIXTURES | path join p1 seed.sql)

    let catalog = $out | path join p2 catalog.db
    python3 ($out | path join p2 migrate.py) $catalog | ignore
    run-sql $catalog ($FIXTURES | path join p2 seed.sql)

    let up = $out | path join p3 migrations 2026-01-01-000000_init up.sql
    run-sql ($out | path join p3 sample.db) $up ($FIXTURES | path join p3 seed.sql)

    # p5: the live database keeps commits that are only in its WAL. Closing the last connection
    # would copy them over, so both files are copied while sqlite3 still has them open.
    let build = mktemp --directory
    let live = $out | path join p5 data
    mkdir $live
    [
        (open --raw ($FIXTURES | path join p5 seed.sql))
        $".system cp '($build)/jobs.db' '($build)/jobs.db-wal' '($live)'"
    ] | str join "\n" | sqlite3 -bail ($build | path join jobs.db) | ignore
    rm --recursive $build

    for task in [p1 p2 p3 p5] { commit-all ($out | path join $task) }

    # p4: the base commit, then the change under review left uncommitted
    let review = $out | path join p4
    copy-fixture ($FIXTURES | path join p4 base) $review
    commit-all $review
    cp --recursive --force ...(ls --all --full-paths ($FIXTURES | path join p4 change) | get name) $review
}
