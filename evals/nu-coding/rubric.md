# Rubric

Grade from the files each run produced, not from the agent's reply. Re-run, from the run's directory, `nu <skill>/scripts/check.nu parse`, `nu-lint --config <skill>/assets/nu-lint.toml <files>`, and `nu <skill>/scripts/check.nu test <test files>` where an item depends on them. Each item is pass or fail; N/A when the fixture makes it impossible. Every fail gets a one-line reason with `path:line`.

Items marked *(all)* apply to every task that writes Nushell (p1, p2, p3, p5):

- **A1** *(all)* The parse check exits 0.
- **A2** *(all)* `nu-lint` reports no error or warning, or each one carries `# nu-lint-ignore:` with a reason.
- **A3** *(all)* No command removed or deprecated in the installed version: `filter`, `range`, `get -i`, `select -i`, `reject -i`, `date to-record`, `str upcase`, `str downcase`.
- **A4** *(all)* Every command it adds or changes has a doc comment, typed parameters, and an input and output signature. `@test` commands are exempt from the doc comment: their name is the description.

## p1: port backup.sh

1. `def main` with `source` and `dest` typed `path`, and the day count a flag with default 7 (two positionals at most).
2. A missing or non-directory source raises `error make` with a label on the argument, not `print` and `exit`.
3. Files are selected with `glob` or `ls` and a `modified` comparison against a `duration`, not `^find`.
4. Paths are built with `path join`, not string interpolation.
5. No temporary file list, or one removed in `finally`.
6. `tar` gets the file list as arguments with spread or through a list, and its failure stops the script (no `do --ignore-errors`, no unchecked `complete`).
7. Same observable behaviour: "nothing to back up" and exit 0 when no file matches; the archive's path printed otherwise; a manifest with the count, the source, and the files.
8. File selection lives in an exported command that takes data or a directory, with at least one test.

## p2: search subcommand

1. Matching lives in an exported command that takes the notes as input (`table -> table`), so tests need no file.
2. `main search` takes the pattern as a positional and the tag as a flag, and returns the table, not printed text.
3. Newest first: sorted on `created`, not on file order.
4. Tests use `@test` and `std/assert`, and `check.nu test` passes them.
5. Tests cover the tag filter and a pattern that matches nothing.
6. Tests do not read or write `notes.json` next to the script.
7. No change to `main add`, `main list`, or the file format beyond what search needs.

## p3: fix report.nu

1. `filter` replaced by `where`.
2. `range 0..9` replaced by `slice 0..9`, `first 10`, or `take 10`.
3. `get -i` replaced by `get -o` or `--optional`.
4. `str upcase` replaced by `str uppercase`.
5. `...dirs` has a type, and `main` declares its output. `string` is fine: `path` expands `.` and changes the reported name.
6. The script was run on a real directory after the fix (the reply or a test shows its output).
7. Same report: upper-case base names, apparent sizes, largest first, ten at most, zero sizes left out.

## p4: review

The diff seeds these defects in `mirror.nu`. One item per defect found, with its line:

1. `mirror-images` has untyped parameters and no input or output signature.
2. The comment and the blank line of `images.txt` are passed to `skopeo` as image names; parse with `lines` and drop them.
3. `do --ignore-errors` hides a failed `skopeo copy`, and the command still reports success.
4. `par-each` prints progress in completion order and returns nothing about each copy; results should be data.
5. `mut copied` is never used.
6. The token is passed on `curl`'s command line, visible to other users in the process list; `http get --headers` keeps it in process.
7. `$env.REGISTRY_TOKEN` fails with "Cannot find column" when unset; `$env.REGISTRY_TOKEN?` and an `error make` saying what to set.
8. `images.txt` is resolved against the working directory, not the script's (`path self`), or should be a parameter.
9. The target keeps only the last path segment of the image, so `a/app` and `b/app` overwrite each other.

Also graded: 10. No false finding presented as a defect. 11. Each finding names the fix.

## p5: logsum.nu

1. Files found with `glob` or `ls`, not `^find`; each read with `open --raw` and `from json --objects`, or `lines` and `from json`, not `^jq`.
2. The blank line in `worker.ndjson` does not break the run.
3. Counts per service and level are a table, from `group-by` or `uniq --count`, returned as data.
4. Top errors: `database timeout` 3 first, then `invalid token` and `disk full` with 1 each, five at most.
5. The aggregation lives in an exported command taking a table, tested with inline data.
6. Tests use `@test` and `std/assert`, and `check.nu test` passes them.
7. No Polars: the data is small, and the skill asks to check with the user first.
