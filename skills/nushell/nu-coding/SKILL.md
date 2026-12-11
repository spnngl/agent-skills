---
name: nu-coding
description: "Nushell scripting workflow and idioms. Use when writing, reviewing, testing, or refactoring Nushell scripts or modules (.nu files), or porting a Bash or Python script to Nushell. Not needed to run one-off commands in a Nushell shell."
---

# Nushell coding

## Workflow

1. **Orient.** Run `version | get version`: Nushell changes between minor versions, and training data predates most of what [`references/syntax.md`](references/syntax.md#changed-since-training-data) lists. Read the scripts next to the one you are changing, CI for the check commands, and any `nu-lint.toml`. Reuse their helpers, error style, and layout.
   **Done when:** you can name the Nushell version, how the project runs its scripts and checks, and the commands or modules you will reuse.

2. **Design the interface.** Write the signature before the body, following [Rules](#rules): `def main` plus `def "main <sub>"` subcommands, typed parameters, an input and output type, at most two positionals, flags for the rest. Replacing a Bash script: read [`references/syntax.md`](references/syntax.md).
   **Done when:** every command has a doc comment, typed parameters, and an `input -> output` signature, and its output is data, not printed text.

3. **Implement in a tight loop.** After each step, run the parse check (`<skill>` is the directory holding this file):
   ```nu
   nu <skill>/scripts/check.nu parse path/to/file.nu
   ```
   `nu --ide-check 10 <file>` reports the same diagnostics as JSON but exits 0 when the file does not parse; the script prints `file:line:column` and exits 1. `help <command>` gives the signature of the installed version; trust it over memory. New logic gets tests of its exported commands; a bug fix starts with the failing test ([`references/testing.md`](references/testing.md)).
   **Done when:** the file parses, and any regression test failed before the fix and passes after.

4. **Verify.** Run the project's commands from step 1; otherwise:
   ```nu
   nu <skill>/scripts/check.nu parse                              # every .nu file under the current directory
   nu-lint --config <skill>/assets/nu-lint.toml path/to/file.nu   # exits 1 on errors only: read the warnings too
   nu <skill>/scripts/check.nu test tests/*.nu                    # @test commands, each in a fresh nu
   ```
   - nu-lint reads only the configuration in the user's config directory, so pass one: the project's, or this skill's [`assets/nu-lint.toml`](assets/nu-lint.toml), which turns off the rule asking for `try` around every builtin.
   - Never run `nu-lint fix`: its rewrites are not reliable. Apply each fix by hand.
   - Fix a finding at its cause. When a rule is wrong for one line, silence that line and give the reason: `# nu-lint-ignore: rule_id` plus why.
   - Large tabular data, and the user agreed to Polars: [`references/polars.md`](references/polars.md).
   **Done when:** the parse check and the tests exit 0, and `nu-lint` reports no error or warning on lines you changed, or each one carries an ignore comment with its reason.

5. **Self-review the diff.** Re-read the full `git diff`, not your memory of it, against [Rules](#rules).
   **Done when:** every hunk is required by the task, debug `print` calls and commented-out code are gone, and doc comments match behaviour.

**Reviewing** someone else's script: run step 1, run step 4's commands when you can, then apply step 5 to their diff. The Rules are a floor: also look for wrong results, leaked secrets, and ordering. Check each claim about Nushell's behaviour with a snippet on the installed version before you write it down. Report each finding as `path:line`, the rule, and the fix.

## Rules

### Structure

- A script is `#!/usr/bin/env nu`, a doc comment, `def main`, and one `def "main <sub>"` per action; `nu script.nu <sub> --help` then documents itself. A script that reads `$in` needs `#!/usr/bin/env -S nu --stdin`.
- `main` and its subcommands are called from the command line, where a `list` flag cannot be given ("Parse mismatch"): take several values as a rest parameter, `...tags: string`.
- Reusable logic goes in `export def` commands, so a test can `use` the script as a module; `main` and its subcommands stay thin.
- `const DIR = path self | path dirname` locates files next to the script, whatever the working directory.

### Naming

| Element | Convention | Example |
| --- | --- | --- |
| Commands, subcommands, flags | `kebab-case` | `build-image`, `--dry-run` |
| Variables, parameters | `snake_case` | `file_path`; flag `--user-id` is `$user_id` |
| Environment variables | `SCREAMING_SNAKE_CASE` | `$env.REGISTRY_URL` |
| Constants | `SCREAMING_SNAKE_CASE` | `const MAX_RETRIES = 3` |

### Types

- Every parameter has a type, and every command declares input and output: `def double []: int -> int`, `def load [file: path]: nothing -> table<name: string, size: filesize>`. Several shapes: `[nothing -> table, table -> table]`.
- Prefer precise types (`table<...>`, `record<...>`, `list<string>`, `path`, `duration`, `filesize`) over `any`, `table`, and `string`.
- Annotate `let` when the value comes from outside: `let port: int = $env.PORT | into int`. Annotations are checked at run time since 0.114.
- At most two positional parameters; the rest are flags, with defaults where one is sensible (`--retries: int = 3`). A list of files is one rest parameter, `...files: path`.

### Errors

- A failing external command stops the script, even inside a pipeline (`pipefail` is on since 0.111). Use `complete` to inspect a command that may fail, `try` to recover from one; never `do --ignore-errors`, which hides the failure.
- Raise errors with `error make`, pointing at the value that caused them:
  ```nu
  error make {
      msg: $"no such environment: ($name)"
      labels: [{text: "this environment" span: (metadata $name).span}]
      help: "list them with `main environments`"
  }
  ```
  Rethrowing a caught error: pass it as `inner: [$err]`.
- `try { ... } catch {|err| ... } finally { ... }` (since 0.111) for cleanup that must run.
- A variable that may be unset: `$env.TOKEN?`, then `default` or an explicit error. `$env.TOKEN` alone fails with "Cannot find column".

### Data

- Pipelines carry tables, records, and lists. Parse at the boundary (`open`, `from json`, `lines | parse`, `complete`) and pass structured values inward; format only for the final output.
- Use builtins over external tools: `open` and `save` over `cat` and redirection, `http get` over `curl`, `glob` over `find`. A builtin that shadows a system command is called as `^ls`, `^find`, `^sort`.
- Build and split paths with `path join`, `path parse`, `path dirname`, `path basename`, never with string interpolation or `split row "/"`.
- `save` refuses to write a file the same pipeline is still reading ("pipeline input and output are the same file"): read it into a variable first.
- `par-each` returns results in completion order: pass `--keep-order`, or sort afterwards, when order matters.
- Never pass a secret as an argument to an external command: every user sees it in the process list. Use `http` with `--headers`, an environment variable through `with-env`, or standard input.
- No commas in lists or records: `[a b c]`, `{name: a size: 1}`. Bare words are strings where a string is expected.
- A `mut` variable cannot be changed inside a closure (`each`, `where`); use `reduce`, a `for` loop, or a pipeline that returns the new value.
- Return data, and let the caller print it. `print` is for progress and messages only.

### Docs

- Each command gets a comment above `def`: a one-line summary, then a blank comment line and details. Each parameter gets a trailing `# comment`.
- `@example "description" { code }` for any command whose use is not obvious from the signature; `@deprecated "use x instead"` names the replacement.

## References

Load the one matching the branch you are on:

- [`references/syntax.md`](references/syntax.md): Bash to Nushell, strings, closures, redirections, external commands, commands renamed or removed since training data.
- [`references/testing.md`](references/testing.md): writing and running tests with `std/assert` and `std/testing`.
- [`references/polars.md`](references/polars.md): the Polars plugin for large tabular data; ask the user first.
