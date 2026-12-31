# sqlite-expert evaluation

A/B check for `skills/database/sqlite-expert`: run the same five tasks with the current skill and the changed one, or with no skill for a baseline, and grade both against a fixed rubric. It lives outside `skills/` so it is not installed with the skill.

| File | Holds |
| --- | --- |
| [`prompts.md`](prompts.md) | the preamble, the five tasks, and the ten prompts that test when the skill loads |
| [`rubric.md`](rubric.md) | pass/fail items per task, including p4's seeded defects |
| [`setup.nu`](setup.nu) | creates a fresh working directory per task, databases included |
| `fixtures/` | what each task starts from: `files/` is copied, the SQL next to it fills the databases |
| `grade/` | for the grader only: checks of p2 and p3, and proofs of what the rubric says about p1, p4, and p5 |

It needs `nu`, `sqlite3`, `python3` with SQLite 3.38 or later, `cargo`, and a C compiler: the crates build their own SQLite.

## Run

1. Export both versions: `git archive HEAD skills/database/sqlite-expert | tar -x -C /tmp/old` for the current one, a copy of the working tree for the new one.
2. Run `nu evals/sqlite-expert/setup.nu <directory>` for each of `/tmp/runs/old-1`, `old-2`, `new-1`, and `new-2`.
3. For each directory and each task, start a fresh agent with no other context, giving it the preamble and the task from `prompts.md`, the matching skill, and its working directory.
4. Grade every run with `rubric.md` by a separate agent or by hand, without saying which version it used.
5. When the skill's description changed, run the ten trigger prompts.

Freeze the rubric before the runs. When a change adds guidance, add the rubric items that test it first, then run.

**Done when:** the new skill passes every item the old one passed, and fails none of the items its change targets.

After a new version of SQLite or Diesel, run the proofs again: a fact in the rubric or in the skill may have changed.

## Results

None yet.
