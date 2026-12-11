# nu-coding evaluation

A/B check for changes to [`skills/nushell/nu-coding`](../../skills/nushell/nu-coding/): run the same five tasks with the current skill and the changed one, or with no skill for a baseline, and grade both against a fixed rubric. It lives outside `skills/` so it is not installed with the skill.

| File | Holds |
| --- | --- |
| [`prompts.md`](prompts.md) | the preamble and the five tasks |
| [`rubric.md`](rubric.md) | pass/fail items per task, including p4's seeded defects |
| [`setup.nu`](setup.nu) | creates a fresh working directory per task |
| `fixtures/` | p1's Bash script, p2's notes script, p3's broken script, p4's base and the change under review, p5's logs |

## Run

1. Export both versions: `git archive HEAD skills/nushell/nu-coding | tar -x -C /tmp/old` for the current one, a copy of the working tree for the new one.
2. `nu evals/nu-coding/setup.nu /tmp/runs/old` and `nu evals/nu-coding/setup.nu /tmp/runs/new`.
3. For each task, start a fresh agent with no other context, giving it the preamble and the task from `prompts.md`, the matching skill, and its working directory. Run the ten in parallel.
4. Grade every run with `rubric.md` by a separate agent or by hand, reading the produced files.

Freeze the rubric before the runs. When a change adds guidance, add the rubric items that test it first, then run.

**Done when:** the new skill passes every item the old one passed, and fails none of the items its change targets.

## Results

| Date | Old | New | Notes |
| --- | --- | --- | --- |
| 2026-12-11 | 38/55 (no skill) | 51/56 | First version against no skill, graded blind. p1 5 vs 11, p2 8 vs 11, p3 6 vs 10, p4 11 vs 8, p5 8 vs 11. Without the skill, tests ran under no standard runner and scripts kept a shell shape (string paths, `print` and `exit`). With it, the p4 review missed the token in the process list, because `references/syntax.md` showed a token passed to `curl`, and claimed a wrong `split row` behaviour. After grading, the rubric stopped requiring a parameter comma, accepted `take 10`, `ls` and a `string` directory type, and exempted `@test` commands from doc comments; the scores above use the corrected rubric. |
| 2026-12-11 | 51/56 | p1 11/12, p4 11/11 | Rule against secrets in arguments, review guidance to check claims by running them, tests for new logic. Only p1 and p4 were run again: p1 now writes tests, p4 finds all nine defects with no false claim. |
