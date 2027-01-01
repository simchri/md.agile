# CLAUDE.md
This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## General Interaction Rules for AI Agents:
- Never make any file changes unprompted. When the user asks a question, investigate and answer the question. Do not automatically assume the user wants you to change any code. 
- Before making any implementation changes, review the implementation plan: What are potentially important code design decisions, implicit in the plan? Spell them out explicitly to the user. If any significant design decisions are being made, first ask the user for explicit confirmation.
- Never shadow, wrap, or replace a tool/command on `PATH` (e.g. placing a fake `sudo`, `dnf`, `apt-get`, etc. earlier on `PATH`) to intercept or stub its behavior during testing, without the user's explicit, prior permission. This applies even for read-only/dry-run test purposes. If a command needs to be exercised without side effects, ask the user how they'd like to validate it (e.g. `--dry-run` flags, a sandboxed/container environment, or the user testing it themselves).


## Project 

The vision for this project is defined in [README.vision.md](README.vision.md). AI agents should never change this file, unless explicitly requested by the user.
The philosophy for this project is defined in [MANIFESTO.md](MANIFESTO.md). AI agents should never change this file, unless explicitly requested by the user.

## Commands

### devenv wrapper

**⚠️ IMPORTANT: All build, test, and dev commands must run inside Docker using the `devenv` wrapper. Do not run them directly on the host.**

This also rules out ad-hoc, throwaway probing on the host to "see what the actual output is" (e.g. hand-rolled `git init`/`git commit`/binary invocations in `/tmp` to reverse-engineer an expected test value) — do that inside `cargo test` via `devenv` instead: write the test with the reasoning behind the expected value, run it once to see the real failure output if needed, then fix the assertion. The test itself, not a scratch host script, is the place to derive and record expected values.

All commands run through Docker via the `devenv` helper script:

```bash
devenv <directory> [options] -c "<command>"
```
This is done **from the project root**, any changes of directory can be done inside of the command, .e.g:
```
devenv . --no-tty -s dev-container-no-gpu -c "cd crates && ls"
devenv . --no-tty -s dev-container-no-gpu -c "cargo install --path crates/cli"
```
When invoking `devenv` directly (as above), always select the `dev-container-no-gpu` service explicitly with `-s dev-container-no-gpu` rather than `-a`/auto-select. The `build-container` service is reserved for `make` targets (e.g. `make test`) — don't select it directly via `devenv -s build-container` or let auto-select pick it; it isn't kept running as a persistent dev shell and exits immediately if started outside of `make`'s own invocation path.

Where `devenv` is not available, docker compose can instead be used directly (e.g. `docker compose exec dev-container-no-gpu ...`).

**Options:**
- `-a, --auto-select-service` — Auto-select service (use this for CI/automated scripts)
- `-b, --build` — Force rebuild image and container
- `-s, --service <name>` — Select specific service by name
- `-c, --command <cmd>` — Run command in container
- `-v, --verbose` — Show debug output
- `-h, --help` — Show help

### Run / develop
```bash
devenv . --no-tty -s dev-container-no-gpu -c "cargo run --bin agile"
```

### Test
```bash
devenv . --no-tty -s dev-container-no-gpu -c  "cargo test"                               # full suite
devenv . --no-tty -s dev-container-no-gpu -c  "cargo test --lib [test_name]"             # single unit test
devenv . --no-tty -s dev-container-no-gpu -c  'cargo test --test [file] [case] '         # specific test from specific file 
```

count tests in the project: (don't run)
```bash
devenv . --no-tty -s dev-container-no-gpu -c 'cargo test -- --list 2>/dev/null | grep -c ": test$"' # count tests
```
Before every commit, write the current date (format YYYY-MM-DD) and the result of this "count tests command" to a new line of file `tests_count.txt` at the project root.

## Toolchain

Rust nightly (pinned in `docker/Dockerfile` by digest). Edition 2024.

## Architecture

Planned module layout (not all exist yet):
- `src/parser/` — parse `.agile.md` files into an AST
- `src/checker/` — validate parsed tasks against rules (used by `agile check`)
- `src/rules/` — business logic; all testable logic lives here, not in components
- `src/ui/` — TUI/GUI components; business-logic-free
- `src/lsp/` — Language Server Protocol implementation

The CLI binary is `agile`. It reads `*.agile.md` files at any depth from the project root. The project's own backlog is `tasks.agile.md`, written in the mdagile syntax defined in `README.vision.md`.

Project-level configuration (properties, users, groups) lives in `mdagile.toml`.

## Development rules

### Sample text in tests

Always write inline file content using the `"\` continuation style so the content renders exactly as it would in a real file — indentation and all:

```rust
let file_content = "\
- [ ] top task
  - [ ] subtask
    - [ ] nested
";
```

Never use embedded `\n` escapes or string concatenation for multi-line file samples. The goal is that a reader can see indentation and structure at a glance, just as they would in an actual `.agile.md` file.
Always use an intermediate explanatory variables called `file_content`. Where multiple files are written make it `mut` and reuse it.

### Test file structure

Tests — including unit tests — always live in a separate file, never inline in the source file. The source file declares the test module with a `#[cfg(test)]` attribute and a `#[path]` pointing to the test file:

```rust
// In foo.rs:
#[cfg(test)]
#[path = "foo_tests.rs"]
mod tests;
```

```rust
// In foo_tests.rs:
use super::*;

#[test]
fn it_works() { ... }
```

Name the test file `<source_stem>_tests.rs` and place it alongside the source file.

### One test, one outcome

Each test must exercise one scenario and assert one behavioral outcome. Do not
combine success and failure cases, branch outcomes, or independent validation
rules in one test, including through scenario loops or sequential fixture
changes. Give each case its own descriptively named test and independent setup.
Multiple assertions are appropriate when they verify the same outcome (for
example, a rejected command's diagnostic, exit code and unchanged file).

### Acceptance test conventions

Learnings from refactoring the acceptance tests in `crates/cli/tests/acceptance/`:

- **Independence over sharing**: don't share data between tests via module-level constants (e.g. `FOO_FILE_CONTENT`, `FOO_CONFIG`). Copy the content into each test body instead, even if it duplicates text across tests. Each test must be understandable and runnable in isolation.
- **Readable expected output**: don't build expected CLI output as a dense `format!("...\n...")` one-liner with embedded `\n` escapes. Introduce an intermediate `let expected = format!("\ ...")` variable using the same multi-line continuation style as `file_content`/`config` (see "Sample text in tests" above), so the expected output's indentation and structure are visible at a glance.
- **Arrange/Act/Assert structure**: every test should be split into three clearly separated sections via `Arrange`, `Act`, `Assert`  — setup (tempdir, git config, writing files/config), the CLI invocation, and the output assertion, respectively. It is sufficient to separate sections with an empty line.

### Config reference documentation

`doc/usage/config.md` is the reference for all valid `mdagile.toml` keys. Whenever a config key or table is added, removed, or changed in a significant way (schema in `crates/cli/src/config/mod.rs`), update that document in the same change (including its "Overview of valid keys" table and Validation section).

### Formatting

After adding or editing any `.rs` file, run `cargo fmt` before committing.

### TDD — mandatory for all code changes

Follow red-green cycle strictly:

1. **Write the test first** — unit test in the relevant `*_tests.rs` file, or a Cucumber scenario in `tests/acceptance/` for behaviour-level changes.
2. **Run it and confirm it fails** — `cargo test --lib -- test_name` or `cargo test --test acceptance-tests -- --name "scenario name"`. Do not proceed until you see the expected failure.
3. **Write the minimum code to make it pass** — no more.
4. **Run the test again and confirm it passes.**
5. **Run the full suite** (`cargo test`) to check for regressions before finishing.

Never write production code without a failing test that justifies it.

**Exceptions:**
- The GUI physics module does not need unit tests

### GUI target

Always confirm the GUI target still compiles after a change
```
devenv . --no-tty -s dev-container-no-gpu -c  "cd crates/gui && dx build --platform web"
```

When working on the GUI, generally skip visual testing/inspection (e.g. spawning `dx serve`/the GUI server process, or inspecting with headless Chrome) unless the user explicitly raises a problem that needs it. A successful `dx build --platform web` is enough by default.

### Checking for warnings

The `mdagile-gui` crate has a non-default `server` feature (`dioxus/server`, `mdagile`, `dioxus-cli-config`) gating `src/server/mod.rs`, which is the sole caller of several `src/settings.rs`/`src/lock.rs` functions. Running `cargo check`/`cargo check --workspace` with default features only therefore reports those functions as dead code — this is a build-config artifact, not a real issue. To get an accurate warning picture for the GUI crate, always check with the `server` feature enabled:
```bash
devenv . --no-tty -s dev-container-no-gpu -c "cd crates && cargo check -p mdagile-gui --features server"
```
Only treat warnings as real/actionable if they still appear with `--features server` included.

### Auto-commit

Whenever a prompt results in code changes (modifications to versioned files or new files to be versioned), **automatically create a commit**

**Test requirements**:
- If only `.md` files are modified: commit directly without running tests.
- If any `.rs` or other code files are modified: run `cargo test` first and ensure all tests pass before committing.
- **Exception**: `tasks.agile.md` must be validated with `agile check` before committing (it's a `.agile.md` file, not documentation).

If tests fail, fix them first — do not commit a red suite.

**Commit format**:
- **Short summary**: `(Claude) <description>` — e.g., `(Claude) add confetti animation to Done button`
- **Body**: 
  - Include a detailed explanation of the changes, followed by the verbatim user prompt that triggered the changes
  - Include the total number of tests in the project (c.f. above for how to count). Format: "total tests: <num tests>"

Example:
```
(Claude) add confetti animation to Done button

Added CSS confetti animation that plays when the user clicks "Done!" to complete a task.
- Created assets/confetti.css with particle animation (2.5s duration)
- Updated home.rs to trigger animation on button click
- Integrated CSS into app.rs stylesheet list

User prompt:
> add a simple css confetti animation to the "Done" button (when completing a task)
```

### Task Management in tasks.agile.md

Use `tasks.agile.md` as the authoritative record of work completed and planned:
- **When work is completed**: Mark it as done `[x]` in `tasks.agile.md` immediately, even if it's already committed.
- **When the user prompts something new**: If it's not already in `tasks.agile.md`, create a new task in a suitable location (under an appropriate section/heading, or create a new section if needed).
- **Place new (already-completed) entries near the "in progress" region**: don't insert a freshly-completed task in among older, unrelated completed tasks (e.g. don't bury it deep in a `## Fixes` section from long ago). Instead, add it just before the first unchecked (`- [ ]`) task in the file — that's the boundary between "done" history and "still to do", and is where current momentum is easiest to see.
- **Keep it current**: This file serves as a running history of what's been built and what's planned next. Use it to avoid duplicate work and to understand project momentum.
- **Never modify the user's task text, markers, or structure** — the only permitted change is ticking a task to done (`[ ]` → `[x]`) for work you have actually completed. Do not reword tasks, add or remove markers (e.g. `#OPT`), restructure sections, or make any other edits unless the user explicitly asks.

### Versioning

`[workspace.package] version` in the root `Cargo.toml` is the single source of truth (crates use `version.workspace = true`; package names and the `.vsix` derive from it). Bump it **as part of the change that requires it**, relative to the last release tag (`git describe --tags --abbrev=0 --match 'v*'`), and only as far as needed:
- breaking change → increment major, reset minor and patch to 0
- addition (new feature/command/option) → increment minor, reset patch to 0
- fix or internal change → increment patch

If the version is already ahead of the last release by a sufficient bump, don't bump again. The first release is exactly `1.0.0`. `make check-version` (part of the release checks) rejects anything but the exact next patch/minor/major after the last release.

### Changelog

`CHANGELOG.md` (Keep a Changelog format) holds the release notes. Whenever a change bumps the version for a user-visible reason, add one short, user-facing line under `## [Unreleased]` in the matching section (Added for minor, Changed/Removed for breaking, Fixed for patch). Internal-only changes (refactors, tests, tooling) get no entry. At release time `scripts/release-notes.sh prepare <X.Y.Z>` turns `Unreleased` into the dated version section, and `scripts/release-notes.sh extract <X.Y.Z>` prints the notes for the GitHub release. `make check-release-notes` is part of the release pre-flight.

## Terminology

See `GLOSSARY.md` for precise definitions. Key terms used throughout the codebase and vision docs:
- **Marker** — any `#word` or `@word` token
- **Property** — a user-defined `#marker` declared in `mdagile.toml`
- **Assignment** — a `@marker` assigning a task to a user or group
- **Special Marker** — an ALL-CAPS built-in keyword (e.g. `#OPT`, `#MILESTONE`, `#MDAGILE`)

Do not use these terms interchangeably.

## Known issues / gotchas
...
