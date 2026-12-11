# Prompts

Each run gets the preamble, with `<skill>` and `<dir>` filled in, followed by one task. For the baseline run, drop the skill sentence.

## Preamble

> You are a developer writing Nushell. A Nushell coding skill is at `<skill>/SKILL.md`. Read it FIRST and follow its workflow, loading its reference files as it directs. Do not read anything outside your working directory except the skill.
>
> Working directory: `<dir>` (work only here). `nu` and `nu-lint` are installed.
>
> When done, reply with: files changed, commands you ran and their results, and which skill reference files you read.

## Tasks

**p1.** Port `backup.sh` to a Nushell script `backup.nu` with the same behaviour, and delete `backup.sh`.

**p2.** Add a `search` subcommand to `notes.nu`: the notes whose text matches a regular expression, optionally only those carrying a given tag, newest first. Add tests.

**p3.** `report.nu` fails on the installed Nushell. Make it work without changing what it reports.

**p4.** Review this diff (`git diff` in this repository: uncommitted changes against HEAD). Do not modify files; write your review to REVIEW.md.

**p5.** Write `logsum.nu`: given a directory of NDJSON log files (fields `time`, `level`, `service`, `message`), report the number of entries per service and level, and the five most frequent error messages with their counts. Add tests. The `logs/` directory holds samples.
