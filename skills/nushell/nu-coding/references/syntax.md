# Nushell syntax

## From Bash

| Bash | Nushell |
| --- | --- |
| `cmd1 && cmd2` | `cmd1; cmd2`: an error, or an external command's non-zero exit, stops there |
| `cmd1 \|\| cmd2` | `try { cmd1 } catch { cmd2 }` |
| `$?` | `cmd \| complete` gives `stdout`, `stderr`, `exit_code`; or `$env.LAST_EXIT_CODE` |
| `$VAR`, `${VAR:-default}` | `$env.VAR`, `$env.VAR? \| default "value"` |
| `$(cmd)` | `(cmd)` |
| `export FOO=bar`, `unset FOO` | `$env.FOO = "bar"`, `hide-env FOO` |
| `FOO=bar ./cmd` | `FOO=bar ./cmd` |
| `> file`, `>> file` | `o> file`, `o>> file`; for data, `\| save file`, `\| save --append file` |
| `2> file`, `2>&1 \| cmd` | `e> file`, `o+e>\| cmd` |
| `> /dev/null 2>&1` | `o+e>\| ignore` |
| `cmd &` | `job spawn { cmd }` |
| `read var` | `let var = input` |
| `cat f1 f2` | `[f1 f2] \| each {\|f\| open --raw $f } \| str join` |
| `for f in *.md` | `for f in (glob *.md) { ... }` |
| `find . -name '*.rs'` | `glob **/*.rs` |
| `stat $(which git)` | `^stat ...(which git).path` |
| line continuation `\` | wrap the command in `( )`, or start the next line with `\|` |

`&&` and `||` are parse errors; `and` and `or` are the boolean operators.

## Strings

| Form | Syntax | Use for |
| --- | --- | --- |
| Bare word | `main`, `--name value` | a single word where a string is expected |
| Single-quoted | `'C:\path'` | no escapes: paths, regular expressions |
| Double-quoted | `"line\n"` | C-style escapes |
| Interpolated | `$"value: ($x)"`, `$'value: ($x)'` | values in a string; `$"value: $x"` prints `$x` literally |
| Raw | `r#'any "quotes" here'#` | multi-line text with quotes |
| Backtick | `` `./my dir/*.txt` `` | paths with spaces, globs |

## Closures and blocks

- A closure names its parameters: `ls | each {|file| $file.name }`. There is no implicit `$it` in closures; `where $it > 1` is a row condition, not a closure.
- Style: no space between `{` and `|`. `{ | x | ... }` parses, but is not the project style.
- `$in` is the block's pipeline input: `def double []: int -> int { $in * 2 }`. Capture it first (`let input = $in`) when the first statement would otherwise consume it.
- A closure cannot change a `mut` variable from outside ("Capture of mutable variable"): use `reduce --fold`, `for`, or return the value.

## External commands

- `^name` runs the external even when a builtin has the same name: `ls`, `cp`, `mv`, `rm`, `mkdir`, `find`, `sort`, `open`, `which`, `ps`, `du`, `date`, `sleep`, `echo`.
- External output is a string: `^git status --porcelain | lines`, `^kubectl get pods -o json | from json`.
- A variable is passed as one argument, never split on spaces. Pass a list as several arguments with spread: `^git log ...$args`.
- A flag carrying a value is one string: `^git commit -m $"feat: ($name)"`, `^tar --directory $"($root)/out"`.
- Arguments are visible to every user in the process list. Never pass a secret as one: use a builtin (`http get --headers {Authorization: $"Bearer ($token)"} $url`), the tool's environment variable (`with-env {GH_TOKEN: $token} { ^gh api user }`), or its standard input.
- A non-zero exit raises an error, inside pipelines too (`pipefail`, on since 0.111). `complete` captures it instead.
- `def --wrapped name [...rest] { ^tool ...$rest }` passes unknown flags through; `def --env` keeps `cd` and `$env` changes made by the command.

## Records and tables

```nu
{name: john age: 30}                   # record; no commas, space after the colon by style
[[name age]; [john 30] [jane 25]]      # table literal
$record.field?                         # null when missing, instead of an error
$table | get -o column                 # same for columns
```

## Changed since training data

Checked against Nushell 0.117. Code from older examples fails or warns:

| Old | Current | Since |
| --- | --- | --- |
| `filter {\|x\| ...}` | `where {\|x\| ...}` | removed |
| `range 0..2` | `slice 0..2` | removed |
| `get -i`, `select -i`, `reject -i` | `-o` (`--optional`) | removed |
| `date to-record` | `into record` | removed |
| `str upcase`, `str downcase` | `str uppercase`, `str lowercase` | deprecated 0.114 |
| a failing external mid-pipeline is ignored | it stops the script (`pipefail`) | 0.111 |
| `try` / `catch` only | `try` / `catch` / `finally` | 0.111 |
| `let x: int = ...` checked at parse time only | also checked at run time | 0.114 |

When a command or flag is not found, run `help <command>`, or `help commands | where name =~ <word>`: the installed version wins over any example.
