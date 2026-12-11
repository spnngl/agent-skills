# Testing Nushell

## Writing tests

Put tests in a file of their own, next to the script, and import the commands under test. A script with `def main` can be imported as a module; its exported commands are what tests call.

```nu
# build.test.nu
use std/assert
use std/testing *
use build.nu [image-tag]

@test
def "image tag includes the short commit" []: nothing -> nothing {
    assert equal (image-tag --commit 0123456789abcdef) "main-0123456"
}

@test
def "an empty name is rejected" []: nothing -> nothing {
    assert error { image-tag --name "" }
}

@test
@ignore
def "pushes to the registry" []: nothing -> nothing { }
```

- A test is a command marked `@test`; its name says the behaviour, as a sentence. The runner calls it by name, and a call cannot be quoted: start the name with a letter, and use only letters, digits, spaces and `_ . , : / + -` (no apostrophes).
- One behaviour per test. Build inputs inside the test; do not depend on another test's state.
- Test the exported commands with data, not `main` with printed output. Code that runs an external tool is tested through a parameter that takes its output as data.
- Clean up temporary files with `try { ... } finally { rm --force $file }`.

## Hooks

```nu
@before-all
def setup []: nothing -> record { {dir: (mktemp --directory)} }

@before-each
def each-setup []: nothing -> record { {started: (date now)} }

@after-all
def teardown []: record -> nothing { rm --recursive --force $in.dir }

@test
def "writes the manifest" []: record -> nothing {
    let manifest = $in.dir | path join manifest.json
    write-manifest $manifest
    assert ($manifest | path exists)
}
```

- `@before-all` runs once per file and returns the context record; `@before-each` runs before each test, and its record is merged into the context.
- The test and `@after-each` receive the context as input, so they declare `record` input; `@after-all` receives the `@before-all` record.
- In a file with neither `@before-all` nor `@before-each`, tests get no input and declare `nothing`.
- Each hook and test runs in its own `nu`: share state through the context or files, not variables.
- `@after-each` runs even when the test fails. A failing `@before-all` is reported once, and the file's tests do not run.

## Assertions

`use std/assert` gives `assert <condition>`, `assert not`, `assert equal`, `assert not equal`, `assert less`, `assert less or equal`, `assert greater`, `assert greater or equal`, `assert length`, `assert str contains`, and `assert error { code }`. Each takes an optional message as its last argument. `assert equal` compares tables and records by value; sort lists first when order does not matter.

## Running tests

Nushell ships the attributes, in `std/testing`, but no test runner. This skill's script runs them (`<skill>` is the skill's directory):

```nu
nu <skill>/scripts/check.nu test path/to/build.test.nu
```

It runs each `@test` command in a fresh `nu` with the hooks above, reports `@ignore` ones as skipped, and exits 1 when a test fails or none is found. Test files are sourced, so pass test files only, never a script whose top level does work. A project that already runs `nupm test` or its own runner keeps it.
