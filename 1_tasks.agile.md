- [x] post initial vision!
- [x] refine and clean up

# More Cli stuff
- [x] for any "list" command, add arguments "--next <count>" / "-n <count>"  show only the first <count> entries of whatever is listed.
- [x] idem "--last" ...

- [x] add subcommand (alias) "agile list tasks" should do the same as "agile list"

- [x] data structures suitable for parsing
- [x] implement a proper parser for tasks
- [x] integrate the parser into existing functions
- [x] next task uses parser, "location" added to each task struct

## small cli fixes
- [x] "tasks" is an alias for task subcommand

## First basic checks
- [x] agile check subcommand created
- [x] Check for wrongly indented task (task that is surrounded by newlines but indented like a subtaks)
  any operation that parses tasks lists should immediately stop on encountering this error. The error should be printed, including file path and line number

- [x] iterate on the first error message
  - [x] proper coloring
  - [x] indenting
  - [x] other highlighting
    Bottom Line: It should be a really ergonomic, nicely readable error message, but which could also be parsed (machine readable)


## Fixes
- [x] clarify the command name - is it "agile" or "mdagile". The produced binary seems to be "mdagile". Check again what is says in the "vision" file, then fix accordingly
  Binary is now explicitly named "agile" via [[bin]] in Cargo.toml, matching vision.md

## First Minimal Language Server
- [x] hello world language server mode implemented into cli tool, command `agile `
- [x] wrongly indented task check is working in lsp
- [x] testing for first lsp feature
- [x] refactor and understand


## First Language Server Protocol (LSP) Features

- [x] LSP Phase 1: Core Foundation (Hello World)
  Entry point: `agile lsp` (stdin/stdout JSON-RPC)
  - [x] Create src/lsp/protocol.rs — LSP message types (serde)
    - [x] InitializeRequest/Response
    - [x] DidOpenTextDocument / DidChangeTextDocument notifications
    - [x] PublishDiagnosticsNotification
    - [x] JsonRpc message wrapper
  - [x] Create src/lsp/mod.rs — Main server loop
    - [x] Read JSON-RPC from stdin
    - [x] Dispatch to handlers
    - [x] Write responses to stdout
  - [x] Create src/lsp/handler.rs — Request handlers
    - [x] handle_initialize() — respond with server capabilities
    - [x] handle_did_open() — track opened documents
    - [x] handle_did_change() — re-validate on content changes
    - [x] handle_shutdown() — cleanup
  - [x] Wire up Command::Lsp in src/main.rs
  - [x] Create tests/lsp_basic.rs — acceptance tests
    - [x] initialize request/response
    - [x] document open/change/close tracking
  - [x] All tests pass

- [x] LSP Phase 2: Real-time Validation
  - [x] Create src/lsp/diagnostics.rs — Convert Issue → LSP Diagnostic
    - [x] Map error codes to severity
    - [x] Include error message, code, help text
  - [x] Integrate with existing checker::run()
  - [x] Validate on textDocument/didOpen and didChange
  - [x] Publish diagnostics for all errors
  - [x] Create tests/lsp_diagnostics.rs — validation tests
    - [x] All error types generate correct diagnostics
    - [x] Multiple errors aggregated
    - [x] Clean files produce no diagnostics
  - [x] Test with real .agile.md files

## More basic Syntax Checks and Quick Fixes
- [x] wrongly indented task description
  task description starts exactly here, at the same location as the "[ ]".
  This applies to every line of the task description.
  - [x] agile check
    Some more dummy subtask content to test the visual appearance of the indentation. Lorem ipsum dolor sit amet,
    consectetur adipiscing elit. Donec a diam lectus. Sed sit amet ipsum mauris.
    Maecenas congue ligula ac quam viverra nec consectetur ante hendrerit.
    Donec et mollis dolor. Praesent et diam eget libero egestas mattis sit amet vitae augue.
    Nam tincidunt congue enim, ut porta lorem lacinia consectetur. Donec ut libero sed arcu vehicula ultricies a non tortor.
    Lorem ipsum dolor sit amet, consectetur adipiscing elit. Aenean ut gravida lorem.
  - [x] agilels hint
  - [x] agilels quickfix: fix indentation
- [x] missing space between task box and beginning of task title
  - [x] agile check
  - [x] agilels hint
  - [x] agilels quickfix: Add space

## Subtasks are Mandatory
- [x] detect parent task incorrectly marked as done, even though subtasks are not done
  - [x] agile check
  - [x] agilels hint
    Note: For now- no quickfix. Users should decide if subtasks can be deleted, cancelled or marked done

## GUI prototype
- [x] overview of suitable GUI frameworks
  suitable framework must:
  - compile natively to windows and linux. Mobile not required atm
  - support nice animations for "moving post-its over a canvas"
  - be lightweight and performant
  - popular and well supported
  - styling with css
- [x] GUI framework selected: Dioxus
- [x] Hello world GUI app running
- [x] prototype runs: Empty canvas, divided into three rows, narrow top row, wide middle row, narrow bottom row. Separated by simple black lines.
- [x] load title of next task onto post-it
- [x] next task dynamically updated on file changes
- [x] make all information of task available on the frontend side of the UI
  - [x] render subtasks as well in the post it
    just clip if not enough space. keep post-it side constant)
- [x] place post-it along top-left → bottom-right diagonal based on subtask completion progress (done in bottom-right corner)

- [x] task post-it can be opened by clicking
  - [x] task modal then takes up most of the available screen and overlays all other elements
  - [x] modal is made scrollable
  - [x] all content can be viewed
- [x] load in backlog tasks along the top row
  load the ten next tasks in the backlog
  - [x] backlog task post-its are a bit smaller than task in progress
- [x] handle all task post-its the same way in the code. Not different items
  This implies that multiple post its can be in the middle part of the view, moving over the screen- that's what we want!
  - [-] assign new css classes, when at least one sub-task is checked (larger box)
  - [x] all post its are conceptually handled the same way
- [x] display the last ten tasks that were done along the bottom row
  - [x] done task post-its are a bit smaller than task in progress
- [x] refactor: each TaskView lives in its own signal (vector of 50 pre-allocated slots; backend tasks beyond the limit are dropped)
- [x] z-ordering: Last changed task is moved to front

## Additional (Simple) Syntax & Validations
- [x] no empty boxes "[]"
- [x] no boxes filled with anything else
- [x] refactor: "ParsingIssues" to Partial Item, to avoid adding more and more fields here
- [x] Quickfix for [X] --> "[x]"
- [x] Quickfix for other invalid boxes --> "[ ]"
- [x] indication for when quickfix available


##  Properties and first Settings

- [x] Create config module: parse property definitions from mdagile.toml
  Adds `src/config/` with `Config::from_str` and `Config::load`. Reads `[Properties.<name>]`
  sections using the `toml` crate; validates the file is well-formed TOML.

- [x] BUG: board broken
- [x] BUG: language server not found by nvim (some config stuff?)
  --> cany needed update. Since we added the tty flag as default in devenv, cany needs to do --no-tty

- [x] post mortem: add some non-regression checks to the GUI
  Seems like we are kind of limited here, unit test, ok, otherwise best idea seems to be
  - [x] add some UTs
  - [-] smoke test, that checks if warnings are issued.
    Will be slow and require playwright to find any actual issues (server dormant with no clients connected) -> don't do

- [x] some GUI fixes - for the fun of it!
  - [x] tasks properly sized and positioned
    - [x] scale size of task post-its (done and backlog) with viewport size. height should match exactly the height of the "separator" sections
    - [x] post-its positions in backlog and progress exactly aligned with the separator sections
    - [x] .. then make the post-its just a little bit smaller (like 5px or so)

- [x] GUI style improvements, red, green coloring, sepia tint, monospace
  - [x] pastel green text color for done tasks
  - [x] pastel red color for cancelled tasks
  - [x] sepia tint of the board
  - [x] use a monospace font
  - [x] Problem: text on some tasks does not fit on the card. Don't render text all the way to the bottom of the task, but have a fade-out shadow gradually hide it (fading into the color of the task card). Make tasks with a lot of overflowing text more visually appealing

- [x] GUI: don't update (get tasks) while a task is maximized

## GUI 1.0
- [x] test case / script:
  - [x] launches a gui instance via dx pointing to a fixture directory
  - [x] simulates tasks with subtasks being created (backlog)
  - [x] lorem ipsum text in tasks
  - [x] simulates tasks being marked done, so that they continuously progress over the board
  - [x] multiple tasks are in progress at the same time
  - [x] at least one task "overtakes" other tasks
  - [x] plays the whole thing on repeat
- [x] Repel/spread: overlapping in-progress cards push each other apart
  Cards that would overlap negotiate their position along (or perpendicular to)
  the diagonal so none fully obscure another. Progress still determines the
  rough position; the spread is only the local adjustment needed to avoid overlap.
  - [x] refactor the current code, to easily accomodate setting both x and y postion for each card explicitly.
  - [x] the normal target position is the current diagonal postion
- [x] rework repel to be fully 2D (also spread left-right, not just perp to axis)
- [x] repel fixes
- [x] experiment with other designs for backlog and done sections
  Style with gradients

- [x] some installability improvements

- [x] #feature: Property & Assignment validation #foo
  Detect undefined #property markers and @user/@group assignments
  Note: property markers are only recognized in the task title (#here #they #are #ignored)
  - [x] Read mdagile.toml config in checker; pass config to rules
  - [x] Detect undefined '#property' markers in tasks
    - [x] basic detection and errors '#foo' '#bar'
      - [x] agile check
        - [x] bug: diagnostic column indication is wrong (seems to be always at 0)
          - [x] reproduce in a test case (failing)
          - [x] fix (make test pass) #OPT
      - [x] language server
        - [x] quickfix to add a respective toml entry
        - [x] dynamically update the diagnostics, after e.g. quickfix was applied
  - [x] "go to definition" to toml entry
    - [x] go to def in lsp
    - [x] Implement fuzzy matching to suggest close matches (typo detection)
    - [x] Test with common typos: '#Feature', '#feat', etc.
  - [x] Detect undefined '@user' and '@group' assignments
    - [x] basic implementation
    - [x] bug: ('@bob') ('#someundefproperty') asdf'#anotherundefprop' -> Done
    - [x] Suggest close matches for misspelled names
  - [-] Update error formatter for new error codes
  - [x] GoTo for '@assignments'
    - [x] basic implementation @alice
    - [x] BUG: go to definition does not work if the assignment or feature marker is not separated by whitespace e.g. some'#feature' hernameis@alice -- the used assumption is that there will always be whitespace is wrong
      - [x] fix
      - [x] refactor: The detection logic of markers and properties in files should be centralized to avoid bugs like above
  - [x] "2. (feature) validation by programmer"
  - [x] "1. (feature) implementation"
  - [x] "bar"
  - [x] "baz"

- [x] #feature syntax highlighting for #OPT
  - [x] "2. (feature) validation by programmer"
  - [x] "1. (feature) implementation"
- [x] #feature syntax highlighting for '#MILESTONES'
  - [x] basic implementation
  - [x] double check details of #MILESTONE handling. AI did something weird here. Handled it a bit like a normal property
    - [x] '#Milestone' --> undef property. OK
    - [x] #MILESTONE not a highlighted as keyword here
  - [x] #MDAGILE double check #MDAGILE special marker handling - should this be highlighted as keyword here?
    No! config keys still to be implemented - re-visit later. N.B. MDAGILE tag currently never highlighted, but that's ok since keys are not implemented anyways
  - [x] "2. (feature) validation by programmer"
  - [x] "1. (feature) implementation"

- [x] #feature: syntax highlighting for assignments: asdf@alice
  - [x] "2. (feature) validation by programmer"
  - [x] "1. (feature) implementation"

- [x] syntax highlighting for '#properties'

- [x] introduce a logging library for the CLI crate and replace raw `eprintln!` calls with structured log calls (uses `tracing`, controlled by `AGILE_LOG`)

#MILESTONE: Some milestone

- [x] Missing required subtasks
  Detect when a task has a property (e.g. '#feature') but lacks required subtasks
  - [x] Match quoted subtasks in tasks against property definitions from mdagile.toml
  - [x] Handle multiple properties on same task
  - [x] Handle nested properties (e.g., '#feature' that includes '#review')
  - [x] Provide helpful error with list of missing subtasks
  - [x] Tests: single property, multiple properties, nested properties

- [x] E010 acceptance test
  End-to-end CLI test for E010 in tests/check.rs (spawns real binary with a temp project).
  All other rules (E001, E008…) already have coverage at this level; E010 needs the same.
  - [x] missing required subtasks → exit 1 + E010 in stdout
  - [x] all required subtasks present → exit 0

- [x] #feature LSP quickfix for E010 (insert missing required subtasks)
  The IssueData::MissingRequiredSubtasks { missing } payload is already in place.
  The vision explicitly calls out autofix: "use the autofix feature of your text editor
  to quickly add the required subtasks."
  - [x] Add lsp/quickfix/missing_required_subtasks.rs builder
  - [x] Insert each missing quoted subtask as a new child line after the last existing child (or after the task line if no children)
  - [x] Register in the REGISTRY in lsp/quickfix/mod.rs
  - [x] Tests for the quickfix builder
  - [x] validation
  - [x] "2. (feature) validation by programmer"
  - [x] "1. (feature) implementation"

- [x] #feature Check that detects subtasks completely surrounded by quotes (- [ ] "some subtask"), but which are NOT required subtasks
  This syntax is reserved for required subtasks (by #properties) and should not be usable otherwise
  - [x] "1. (feature) implementation"
  - [x] "2. (feature) validation by programmer"

- [x] #foo Allow cancelling required subtasks (subtasks_allow_cancel)
  When a property defines `subtasks_allow_cancel`, individual required subtasks may be cancelled without error
  - [x] Extend `PropertyConfig` with `subtasks_allow_cancel: Vec<bool>` (parallel to `subtasks`)
  - [x] Parse `subtasks_allow_cancel` array from `[Properties.X]` in mdagile.toml
  - [x] Update E010 rule: treat a cancelled required subtask as satisfied only if its allow_cancel flag is true, otherwise report error
  - [x] Tests: cancel allowed, cancel not allowed, mixed array
  - [x] "bar"
  - [x] "baz"

- [x] assignment / completion validation: Ensure only assigned people can mark a task as done.
  This check shall be available whenever we are working in a git repo and an identity for the current user can be retreived.
  This identity is checked agains definitions in the mdagile.toml file. E.g. We could indicate a list of mail addresses there. If the current git identity matches one of the addresses of the user, the user is considerd authenticated
  This feature is not secure in any way, but only aims to provide some gentle nudging towards doing the right thing.
  The check is run using changes in the working copy vs. last committed change. users can overpower this check by just committing anyway
  - [x] Config: extend `UserConfig` with `git_emails: Vec<String>` (identity match) and `git_names: Vec<String>` (fallback match against `git config user.name`)
  - [x] Config: extend `GroupConfig` with `members: Vec<String>` referencing `[Users.X]` keys
  - [x] Resolve current git identity by shelling out to `git config user.email` / `git config user.name` (no new git library dependency)
    - [x] Match email against any user's `git_emails`; fall back to matching `user.name` against `git_names` if no email match
    - [x] If not in a git repo, or no identity resolves, silently skip the whole check (no diagnostic)
  - [x] Retrieve the HEAD version of a file via `git show HEAD:<relpath>`; handle untracked/new files (no HEAD version exists)
  - [x] Detect done-transitions by parsing both the HEAD and working-copy versions and matching tasks/subtasks by title/content (not line number, which is fragile across unrelated edits)
    - [x] A task with no match in HEAD (new file, or title changed alongside status) that is already `[x]` in the working copy is also treated as a transition to check
  - [x] For each detected transition to `[x]`: gather `user`/`group` markers on that task
    - [x] No assignment marker present → skip (anyone may complete an unassigned task)
    - [x] Authorized identities = directly assigned `user`s + members of any assigned `group`
    - [x] Authorized if current identity matches ANY of the above; multiple assignees only need one match
  - [x] New rule + error code (next available, e.g. E013) "UnauthorizedCompletion" — reported as an error (exit 1), consistent with all other rules
  - [x] Integrate into `agile check` (this rule needs git + HEAD file content, unlike the pure `&[FileItem]`-only rules in `rules::check_all` — needs its own orchestration path)
  - [x] Integrate into LSP live diagnostics (re-run the same git-based comparison on `didOpen`/`didChange`)
  - [x] Tests
    - [x] authorized direct assignee completes task → no issue
    - [x] unauthorized user completes directly-assigned task → error
    - [x] group-assigned task completed by a group member → no issue
    - [x] group-assigned task completed by a non-member → error
    - [x] unassigned task completed by anyone → no issue
    - [x] multiple assignees, current identity matches one → no issue
    - [x] identity resolved via email match
    - [x] identity resolved via `git_names` fallback when email doesn't match
    - [x] outside a git repo → check silently skipped
    - [x] no git identity configured → check silently skipped
    - [x] new/untracked file with a task created already `[x]` and misassigned → flagged
    - [x] task title changed alongside status change (no HEAD match) → still flagged if misassigned
    - [x] LSP diagnostics test covering this rule

- [x] validation fix: If current user does not appear in mdagile.toml, user should be considered "unauthorized" -> error
  currently, this is not the case, c.f. also comment in md.agile/crates/cli/src/checker/mod.rs:29:6
  - [x] Introduce a `ResolvedIdentity` enum (`Known(String)` / `Unrecognized`) replacing the current `Option<String>` used internally between `resolve_repo_identity` and `rules::unauthorized_completion`
  - [x] `Unrecognized` (identity determined but doesn't match any `[Users.X]`) → always unauthorized for any assigned task; unassigned tasks are unaffected
  - [x] `None` (no identity determinable at all: not a git repo, or `git config user.email`/`user.name` both empty, and no `--as` override) → still silently skip the whole check, unchanged
  - [x] Update/rename existing tests that assumed "identity not in config" silently skips (e.g. `check_authorization_skipped_when_identity_unresolvable`) to expect unauthorized instead

- [x] assignment / completion validation: CI/CD flexibility (identity override + configurable diff base)
  Motivating use case: running `agile check` in a CI/CD pipeline against a PR, where the git identity of the CI runner isn't the PR author's identity, and the code is already fully committed (no working-copy diff against HEAD to detect).
  - [x] New `agile check --as <user-key>` flag: overrides identity resolution entirely with a literal `[Users.X]` key (no email/`git_names` fallback matching)
    - [x] `--as` value not found in `config.users` → `Unrecognized` (unauthorized for assigned tasks), consistent with the general "unknown identity = unauthorized" rule above, not a distinct CLI usage error
    - [x] When `--as` is given, it takes priority over `git config user.email`/`user.name` (the ambient git identity is not consulted at all)
  - [x] New `agile check --base <git-ref>` flag: overrides the hard-coded `HEAD` used for the "old" side of the diff (e.g. `origin/main`, a SHA, or a ref computed by the CI script via `git merge-base`)
    - [x] The "new" side remains the on-disk working directory (unchanged) — covers the common CI case where the PR's code is already checked out; no support for enumerating files from an arbitrary "new" ref (would require `git ls-tree` instead of walking disk)
    - [x] Invalid/non-existent `--base` ref → hard CLI error (distinct failure mode from an authorization violation), not a silent skip
  - [x] Generalize `git::head_file_content` (or add a new function) to fetch file content at an arbitrary ref, validating the ref itself exists (to distinguish "bad ref" from "file doesn't exist at this ref", the latter being a legitimate new/untracked-file case)
  - [x] Tests
    - [x] `--as` overriding a locally-configured git identity
    - [x] `--as` with an unrecognized user key → unauthorized error
    - [x] `--base` comparing two committed refs (no working-copy changes) still detects a `[ ] -> [x]` transition
    - [x] `--base` with an invalid ref → CLI error, not silently skipped
    - [x] combination of `--as` + `--base` together (the CI use case end-to-end)

- [x] validate mdagile.toml config file. `agile check` should return with an error in case of unknown config keys

- [x] validate that any "members" list in mdagile.toml only contains actually defined users.

- [x] rename the mdagile.toml property "emails" to "git_emails" (consistent with git_names)

- [x] bugfix: assignment / completion validation (E013) matched old vs. new tasks/subtasks by bare title text alone, which collides whenever two different tasks have same-titled subtasks (e.g. `property`-required subtasks reuse the same literal title, like "bar"/"baz" in mdagile.toml, across every task carrying that property). This could cause both false negatives (a genuine unauthorized completion goes unflagged) and false positives. Found during a critical code review of recent E013 work.
  - [x] Reproduced with a regression test: two same-titled subtasks under different parent tasks, one with a genuine new transition, one already-done and unchanged
  - [x] Fixed by matching on the full ancestor-title path (root task down to the node) instead of bare title

- [x] when tasks live in a git repo, but the current users identity can not be determined, when runnning `agile check` issue a warning on the terminal (assignment validation not possible etc. ladi ladi da..) . (for lsp, continue just silently skip validation checks)
  - [x] also warn when the project isn't in a git repo at all (not just "in a repo but no identity"), suppressible per-project via `[General] warn_when_not_a_git_repo = false` in mdagile.toml, since some projects intentionally don't use git

## Ordering Tasks
- [x] Invalid order markers — ordered tasks enforcement rules (E014/E015). Scope was narrowed to match what README.vision.md actually specifies (duplicate ranks are forbidden; nothing is said about requiring contiguous numbering, so "gaps" and "malformed syntax" detection were dropped as unwritten/invented spec — discussed and confirmed with the user):
  - [x] E014: reject duplicate ranks among siblings (e.g., two "2." markers)
  - [x] E015: prevent marking a ranked task done while any lower-ranked sibling is still incomplete (not done and not cancelled)
  - [x] Ensure both checks are scoped to the same sibling list only (a rank has no meaning across different parents or nesting levels)
  - [x] Tests: unit tests per rule + acceptance tests (`e014.rs`, `e015.rs`)

## Misc.
- [x] Escaping marker characters: a backslash before a marker character should make it literal text instead of a property/assignment marker (see README.vision.md "Basic Syntax", `not_a_property` example). There's no backslash-escape handling in the parser at all currently — the marker character is always parsed as a marker, regardless of any preceding backslash.

- [x] Checks on ordered subtasks should apply also to mandatory subtasks from properties. The escaping / application logic of the check must be revised

## Code review fixes
- [x] `find_task_files` was not actually respecting `.gitignore`/`.ignore` despite its doc comment claiming so (`WalkBuilder` had `.ignore(false)` and `.git_ignore(false)` set). Fixed by removing those overrides so the walker uses its git-aware defaults. Added acceptance test `list_files_respects_gitignore` in `crates/cli/tests/acceptance/list/files.rs`.
- [x] `parse_milestone_name` accepted the MILESTONE tag glued directly to an alphanumeric suffix (e.g. `MILESTONEfoo` after the leading hash, silently became milestone "foo") with no boundary check. Fixed by requiring a non-alphanumeric character right after the tag. Added unit tests `milestone_tag_glued_to_alphanumeric_suffix_is_not_recognized` and `milestone_tag_with_punctuation_boundary_is_still_recognized` in `crates/cli/src/parser/tests.rs`.
- [x] E013 unauthorized-completion matching collapsed old/new nodes sharing the same ancestor-title path into a single HashMap entry, so duplicate sibling titles (legal, nothing forbids them) could cause an already-done sibling to be false-positively re-flagged. Fixed by matching same-path occurrences positionally (nth old occurrence to nth new occurrence in document order) instead of overwriting a single map entry. Added regression test `duplicate_sibling_titles_are_matched_positionally_not_collapsed` in `crates/cli/src/rules/unauthorized_completion/tests.rs`.
- [x] The parser silently accepted tasks/subtasks with no title text at all (e.g. `- [ ] ` with nothing after the box, or a line consisting only of markers), producing blank entries with zero diagnostics. Introduced a new `ParsingIssue::EmptyTitle` and error code E016 "Empty title", wired into a new `rules::empty_title` check (`check_all`). Added unit tests in `crates/cli/src/rules/empty_title/tests.rs` and an acceptance test file `crates/cli/tests/acceptance/checks/e016.rs`; documented in `doc/checks.md`.
- [x] `resolve_identity_user` matched a git email/name against every configured user by iterating a HashMap, whose order is randomized per process. If two `[Users.X]` entries in mdagile.toml accidentally shared the same email or git name, which user was resolved (for E013 attribution) varied unpredictably across runs, with no config-time error to catch the mistake. Fixed by adding a deterministic `find_duplicate_identity` validation in `Config::from_str` that rejects such config with a new `ConfigError::DuplicateIdentity` before any HashMap lookup can become ambiguous. Added unit tests in `crates/cli/src/config/tests.rs`.
- [x] The LSP silently swallowed any config-load failure (invalid TOML, conflicting mdagile.toml/.mdagile.toml, property/group/identity validation errors) via `.unwrap_or_default()`, falling back to an empty config with zero indication to the user, unlike the CLI which hard-fails with a clear error. This meant every config-dependent check (E007-E013) could silently go dark in the editor. Fixed by tracking config-error state on the LSP `Backend` and, on error, popping a `window/showMessage` notification (once per distinct error, not spammed every keystroke) plus a synthetic diagnostic on the document being validated. Added acceptance tests in `crates/cli/tests/acceptance/lsp/config_error.rs`; documented in `doc/config.md`.
- [x] Follow-up to the LSP config-error fix above: while the config-error diagnostic was shown, the LSP still ran the full rule set (`checker::run`) against the empty fallback `Config`, so every property/assignment marker in the open document was also reported as spuriously undefined (E008/E009) alongside the real config error. Fixed by splitting `rules::check_all` into `rules::check_config_independent` (structural checks only) + the four config-dependent rules, and having the LSP call only the config-independent subset (and skip the E013 authorization check entirely) whenever config loading failed. Added unit tests in `crates/cli/src/rules/tests.rs` and an acceptance test in `crates/cli/tests/acceptance/lsp/config_error.rs`.
- [x] Seven lint rules (`invalid_box`, `uppercase_x`, `missing_space_after_box`, `incomplete_parent`, `wrong_body_indent`, `unrequired_quoted_subtask`, `missing_required_subtasks`) each hand-rolled their own recursive tree walk over `Task`/`Subtask` instead of reusing `rules::for_each_node`, which previously only exposed `(markers, location, indent)` and so could only serve `undefined_property`/`undefined_assignment`. Introduced a `NodeRef<'a>` view (over `Task`/`Subtask`) exposing `location`, `indent`, `status`, `markers`, `body`, `children`, and `parsing_issues`, and changed `for_each_node` to yield it. Rewrote all 7 rules to use the shared traversal, removing ~140 lines of duplicated recursion; `wrong_indentation` was left as-is since it needs depth-tracking and the task-only `preceded_by_blank` flag, which aren't generic node concerns.
- [x] Config discovery (locating `mdagile.toml`/`.mdagile.toml`) was implemented three times with slightly different behavior: `Config::load` and the LSP's `find_config_file`/`config_file_for_path` each independently repeated the file-name existence-check loop, and only `Config::load` detected the "both files present" conflict. Extracted a shared `config::CONFIG_FILE_NAMES` constant plus `config::find_config_file_in`/`config::find_config_file_upwards` helpers; `Config::load` and both LSP call sites now delegate to them instead of re-declaring the file-name list, and the redundant `Backend::find_config_file` wrapper was removed.

- [x] #bug check hint / name "ranked task completed out of order" --> "ordered task completed ..." (rank is priority rank, order is order of subtasks. Update the glossary too, to clarify this globally)

- [x] #bug `agile check` --  "ranked (ordered) task completed out of order" the column indicator always points to column 0. Could be nicer: Point to the ordering number instead
- [x] check other similar checks - is this marker placed logically?


## More CLI features

- [x] create a global overview of the planned CLI structure as some markdown file, with a tree-like view
  - [x] list of subcommands and their functions
  - [x] all flags to each subcommand
  - [x] clearly mark what is already implemented / what's missing
  - [x] let human review and adjust the overview

### ctd cli commands
- [x] remove unused flag: `agile task next --next N`, instead:
- [x] command: `agile task next 3` show the next 3 tasks
- [x] command: `agile task next 1.1` show the first subtask of the next task
- [x] command: `agile task next 2.2` show the first sub-subtask of the second task etc.
- [x] command: `agile task done 2.2` mark the respective task as done, unless this violates any rules on completion of tasks (e.g. subtasks not complete) - then show the error message instead. Efficient implementation, avoid checking the whole project.
- [x] command: `agile task next --mine` show the next task eligible.
  Eligbility --> same rules as for assignment / completion validation
- [x] #bug `agile task next --mine`/eligibility ignored subtask ordering: a `Todo` leaf assigned to the identity was reported eligible/bolded even while a lower-ordered, incomplete sibling (assigned to someone else, or unassigned) still blocked it from actually being worked on. Fixed `rules::is_eligible_for` to exclude ordered children still blocked by `invalid_order::blocked_by_incomplete_lower_order`, matching the same order-blocking semantics already used for E015. Added acceptance tests in `crates/cli/tests/acceptance/task/next_bold_highlighting.rs` covering: an eligible-but-order-blocked leaf under `--mine` (bolds nothing until the blocker completes), the unconditional (no `--mine`/`--as`) case which is unaffected by order-blocking, and an `--as` identity skipped past an order-blocked, differently-assigned leaf in the VER-161 quoted/ordered-subtasks scenario.
- [x] Refactored the "next eligible leaf" concern into a single named function, `rules::is_next_eligible_leaf(node, siblings, identity)`, reused by both the leaf-bolding render walk (`crates/cli/src/cli/common.rs`) and (indirectly, via `rules::is_eligible_for`) task-level `--mine` filtering. This fixed a second latent bug the same refactor exposed: the render walk previously called `rules::is_eligible_for` directly on each candidate leaf, which — for a leaf with no children — never re-derived whether *that specific leaf* was order-blocked by its own siblings (order-blocking was only ever applied when a parent recursed over its children). So a leaf nominally assigned to the identity but order-blocked could still get wrongly bolded even when a later, unblocked sibling was the real next actionable line. Added an acceptance test for this exact scenario (`mine_does_not_bold_an_order_blocked_leaf_assigned_to_identity_even_when_a_later_unordered_sibling_is_the_real_eligible_one`).

- [x] #bug in task output (e.g. agile task next --mine), the assignment markers are not visible ('@someone'). Root cause: for `PropertyRequired` (quoted) subtasks, a trailing marker placed after the closing quote (e.g. `"2. assign review" Gini` with a leading sigil) was parsed into `Subtask.markers` (correctly used for eligibility) but excluded from `Subtask.title` (used for display) — unlike `Custom` subtasks, which already keep markers inline in `title`. Fixed by appending the parsed trailing-marker text to `title` in `parser::parse_file` (the byte-exact `raw_title` used for E010/E012 config matching is unaffected). Updated the `VER_161` acceptance tests in `crates/cli/tests/acceptance/task/next_bold_highlighting.rs` to assert the marker is now shown inline, and a unit test in `crates/cli/src/parser/tests.rs`.

- [x] command: `agile task next --mine --subtask` show the next subtask task eligible.
  goal: represent blocked states properly. I want to be able to model the situation where I am working on other people on a subtask (e.g. assigned to review .. waiting for feedback). This would probably happen in combination with ordering: "1. waiting for review by .. 2. implement feedback"



- [x] mark tasks done from CLI
  - [x] tasks
    - [x] by rank
    - [x] directly by search term
  - [x] subtasks
    - [x] by rank (34.1.3 etc, where subtasks get a nested rank)


### cli refactor:
- [x] "rename agile task next N.M" to "agile task show N.M"

- [x] re-structure the command "agile list" as subcommand to "task"/"tasks", i.e. `agile tasks list ..`
- [x] re-structure "agile list files" to "agile file" (synonym: "files")

- [x] range support for "agile list tasks", syntax `agile tasks list START:END` ranges apply to the top-level only, but show tasks with subtasks

## First GUI write actions
- [x] Mark task as done from GUI
- [x] --kiosk flag to disable any "writing" operations

- [x] GUI: Errors as snackbars - an example for dx snackbars can be found in the project /data/ws/buckett - use that example to implement snack bars here
- [x] inverse to "mark done": mark tasks "not done" from the cli!
- [x] GUI: Un-mark subtasks and tasks as done (mark as "todo")

- [x] GUI board: make in-progress cards draggable with the mouse (click-and-hold to move, follows the cursor while held, other cards keep reacting to its position via the existing physics repulsion, snaps back to normal physics-driven behavior on release)

- [x] GUI: show ordered-subtask numbers in the task card and modal subtask lists, and enforce completion order (block marking an ordered subtask done while a lower-ordered sibling is still incomplete) from both `agile task done` and the GUI, reusing the same rule-violation error handling as other completion checks (e.g. incomplete children).

## ETA
- [x] Replace magic `7.0` day→week conversion literal in `render_trend_equation` with the shared `DAYS_PER_WEEK` constant (also used by `estimate_velocity_with_window`), for consistency after a unit-suffix audit of the plot code.

- [x] `agile when --plot --ascii`: add a second, pure-7-bit-ASCII chart renderer (custom fixed-size character grid, one glyph per cell: hash for total, star for done, equals for total trend, tilde for done trend, colon for today) as an alternative to the default Braille-based `textplots` chart, for terminals without Unicode support. Color is still used where supported; ASCII symbols are the fallback differentiator between the four data lines.

- [x] `--ascii` chart: switch to large, round-looking glyphs (lowercase o for total, lowercase at-sign for done, uppercase O for total trend, zero for done trend, uppercase Q for today) instead of the initial hash/star/equals/tilde/colon set.

- [x] `agile when --plot`: add a `--no-color` flag disabling ANSI color escapes in the chart, legend, and trend-line equations, for both the default and ascii chart backends. Best paired with `--ascii`, since the default Braille chart otherwise can't tell overlapping lines apart without color.

- [x] Add debug-level logging (via the log crate, enabled with AGILE_LOG=debug) throughout the plot/ETA pipeline for troubleshooting: trend line slope and intercept for both series, chart geometry (trend end, today marker position, chart bounds, anchor date), the y axis range computation showing both the data only max and the max including trend line projections, and the intersection math in the ETA computation showing the computed intersection day and why it was accepted or rejected. Tabular renderers log only the row count and column labels, never the individual data points.

- [x] `agile when --plot`: make the ascii render mode use the same canvas size (in terminal character cells) as the default Braille chart, driven by shared width and height constants, so both backends occupy the same on-screen footprint and only differ in resolution/glyph style.

- [x] `agile when --plot`: align the layout of the output surrounding the chart (blank lines, spacing) between the ascii and default render modes, so a blank line appears in the same places in both, e.g. between the date axis labels and the legend.

- [x] `agile when --plot`: add a blank line before the "Trend lines" heading, so it's visually separated from the legend above it.

- [x] `agile when --plot --html`: add a third render mode, alongside the default Braille chart and ascii mode, that writes a self-contained HTML file (inline SVG, no external dependencies) with the same information as the terminal plots: total/done data lines, both trend lines, today marker, legend, trend line equations, latest stats, and ETA text. Written to "<milestone>-plot.html" in the current directory, where <milestone> is the milestone name lowercased and sanitized to lowercase letters, digits, and underscores. Conflicts with ascii mode; respects --fit for the y axis range.

- [x] Extract the trend-line-to-plottable-points logic (converting a fitted `LinearTrend`'s slope/intercept into the two `(x, y)` endpoints over `x in [0, trend_end_x]`) out of the SVG, Braille/textplots, and ASCII renderers, which each independently duplicated this computation, into shared helpers `trend_line_endpoints`/`trend_line_endpoints_f32` in a new `crates/cli/src/eta/trend_geometry.rs` module, with unit tests in `crates/cli/src/eta/trend_geometry_tests.rs` covering zero/negative/flat slopes and the f32 conversion.

- [x] Refactor `crates/cli/src/eta/mod.rs` (previously one 1678-line file) into one file per distinct graph/report output plus shared-logic modules: `chart_terminal.rs` (Braille/ASCII terminal chart), `chart_html.rs` (SVG/HTML chart), `data_dump.rs` (`--data` table), `report.rs` (bare `agile when` list and `--velocity` text), `velocity.rs` (velocity/creep estimation, status transitions), `plot_data.rs` (building `TodoDonePlot` and chart geometry/sampling), `trend.rs` (trend-line fitting and ETA math), `chart_common.rs` (legend/trend-equation rendering shared by both charts), and `date_utils.rs` (unix-days/date conversions), with `mod.rs` reduced to module wiring and public re-exports. Tests split correspondingly into one `<module>_tests.rs` per source file, per the repo's test-file convention; no test coverage was lost (same 42 `eta::` unit tests, all passing).

- [x] Eliminated duplicated plot-data-preparation logic found by a rigorous scan of the `eta` module: `compute_plot_trends` fit the total/done trend lines via two copy-pasted zip-map-collect blocks differing only by weight field, now unified via a shared `fit_series_trend` helper; the `compute_eta(...)`/`compute_plot_y_range(...)` 4-argument unpacking of a `PlotTrends` was repeated at 3 call sites each, now exposed as `PlotTrends::eta()`/`PlotTrends::y_range()` methods; the repeated `render_trend_equations(trends.total_trend, trends.done_trend, trends.geometry.anchor_unix_days, color)` call was wrapped in a new `render_plot_trend_equations(trends, color)` in `chart_common.rs`; `render_textplots_chart`'s near-identical total/done series-building blocks were unified via a `series_f32` helper; `render_ascii_chart`'s duplicated total/done trend-line drawing was unified via `AsciiCanvas::draw_trend_line`; and `chart_html.rs`'s duplicated total/done SVG `<line>`/`<polyline>` rendering blocks were unified via `svg_trend_line_svg`/`svg_polyline_svg` helpers. Pure internal refactor with no behavior change: all 42 `eta::` unit tests still pass unchanged.

- [x] `agile when --plot --html`: made the generated HTML page responsive so the SVG chart and the trend-equations/stats/ETA text below it fit the browser viewport instead of overflowing at a fixed 900px width — added a `viewport` meta tag, wrapped the content in a max-width container, made the SVG scale via `width: 100%; height: auto` (its `viewBox` was already resolution-independent), and let the `<pre>` text blocks wrap instead of overflowing horizontally.

- [x] Removed the flaky `find_free_port_returns_preferred_port_when_available` test in `crates/gui/src/lock_tests.rs` (it bound an ephemeral port, released it, then re-bound it, racing against other concurrent test threads/processes for that exact port number — occasionally another `bind(0)` call would grab it first, making the assert fail). Left this "happy path" of `find_free_port`'s port-binding logic untested; `find_free_port_falls_back_when_preferred_port_is_taken` (its fallback path) remains as the sole regression test.

- [x] Split `crates/cli/src/eta/chart_terminal.rs` further into one file per terminal chart sub-mode: `chart_terminal/chart_terminal_braille.rs` (the default `textplots`-based Braille chart) and `chart_terminal/chart_terminal_ascii.rs` (the `--ascii` fallback, including `AsciiCanvas`), with `chart_terminal.rs` reduced to the shared `render_todo_done_plot` entry point, the `CHART_CHAR_WIDTH`/`CHART_CHAR_HEIGHT` constants shared by both backends' sizing, and module wiring. Pure structural refactor, no behavior/logic change: no tests existed directly against this file before (covered via `when.rs` integration tests) and none were added.

- [x] Strictly separated the old `PlotTrends` struct's mathematical concerns (fitted total/done trend lines, ETA math, over a milestone's physical-unit weight history) from its plotting concerns (downsampling for display, chart axis geometry), which it previously bundled together. `trend.rs` now exposes a purely mathematical `MilestoneTrends` (`total_trend`, `done_trend`, `anchor_unix_days`) via `compute_milestone_trends(plot)`, with no rendering fields at all; a new `chart_trends.rs` module holds the rendering-only `ChartTrends` wrapper (sampled points + `PlotGeometry` + the fitted trends) via `compute_chart_trends(plot, today)`, used only by the three chart renderers (terminal ascii/braille, HTML/SVG). A shared `trend::date_x_values` helper (date-to-x-days mapping) is now the single source of truth for both the pure-math fit and `plot_data::compute_plot_geometry`'s rendering geometry, removing a further duplication. As a deliberate, user-approved behavior change, trend-line fitting (and therefore ETA dates and `--velocity`/creep numbers) now always fits on the milestone's full, undownsampled point history rather than the at-most-96-point series used for chart display — previously downsampling (a rendering-only concern) subtly affected the math. All 845 tests pass unchanged; GUI target still builds.

- [x] Refactored `TodoDonePlotPoint::date` from a raw `YYYY-MM-DD` `String` to a real `chrono::NaiveDate`, added `chrono` as a dependency. Removed the hand-rolled civil-calendar conversion math (`parse_yyyy_mm_dd_to_unix_days`/`format_yyyy_mm_dd_from_unix_days`/`civil_from_days`/`days_from_civil` in `date_utils.rs`, and its duplicate `civil_from_days` in `lifecycle_cache/mod.rs`) in favor of `chrono`'s date arithmetic; `date_utils.rs` now offers `today_date`/`date_from_unix_days`/`unix_days_from_date` (with `date_utils_tests.rs` covering round-tripping). `trend::date_x_values`'s per-point date parsing (which could silently fall back to plain point indices on a parse failure) is gone — dates are now type-checked at construction, so this fallback path was dead code once the type itself guarantees a valid date. All 848 tests pass; GUI target still builds; `agile check` passes.

- [x] Split `trend.rs` further by extracting its ETA-related concerns into two new modules: `eta_math.rs` (pure date/time math — `EtaEstimate`, `MilestoneTrends::eta()`, `compute_eta()`, `eta_for_plot()`, all moved verbatim) and `eta_text.rs` (ETA text formatting/rendering — `format_days_as_span()`, `pluralize()`, `eta_span()`, `render_eta_text()`, also moved verbatim). `trend.rs` is now reduced to purely trend-line fitting: `LinearTrend`, `MilestoneTrends`'s struct definition, `compute_milestone_trends()`, `date_x_values()`, `fit_series_trend()`, `linear_trend()`, and the `DAYS_PER_WEEK` constant. Updated all call sites (`chart_html.rs`, `chart_terminal.rs`, `chart_trends.rs`, `report.rs`) to import from the new modules instead of `trend`. Pure structural refactor, no behavior change: all 848 tests pass (moved, not rewritten); GUI target still builds.

- [x] Reworked `LinearTrend` to carry its own `anchor_unix_days: Option<i64>` (the calendar date its `x = 0` maps to), removing the need for a separate `MilestoneTrends` wrapper struct entirely — `compute_milestone_trends(plot)` now returns a plain `(Option<LinearTrend>, Option<LinearTrend>)` tuple, and every consumer (`eta_math::compute_eta`, `eta_math::eta_for_plot`, `chart_trends::ChartTrends`, `chart_common::render_trend_equations`, `velocity.rs`) was updated to work with two bare `LinearTrend`s instead of unpacking a wrapper type. `compute_eta` now reads its anchor date directly off the `total_trend` line instead of taking it as a separate parameter. Pure structural refactor, no behavior change: all 848 tests pass; GUI target still builds; `agile check` passes.

- [x] Renamed `LinearTrend`'s `intercept_wt`/`anchor_unix_days` fields to `anchor_y_wt`/`anchor_x_d`, adding a doc comment explaining that the `_d` suffix means "unix days" (whole days since the Unix epoch, 1970-01-01 — `unix_seconds / 86_400`) and why that's a convenient day-granularity date representation for arithmetic. Updated every field access across `trend.rs`, `trend_geometry.rs`, `eta_math.rs`, `chart_common.rs`, and their test files accordingly (`plot_data::PlotGeometry::anchor_unix_days`, a distinct field on a different struct, was left unchanged). Pure rename, no behavior change: all 848 tests pass; GUI target still builds; `agile check` passes.

- [x] Changed `LinearTrend::anchor_x_d` from `Option<i64>` to a plain `f64`: a `LinearTrend` only exists once it's been fit through at least two dated points, so its anchor date is always available wherever the trend line itself is — the `Option` never actually varied independently of the line's own presence, making it a needless nullable field. `eta_math::compute_eta` and `chart_common::render_trend_equations` were simplified accordingly (no more unwrapping a separately-optional anchor date). Pure structural refactor, no behavior change: all 848 tests pass; GUI target still builds; `agile check` passes.

- [x] Added a `--no-markup` flag to `agile task next`: disables the ANSI bold/color rendering of the next-eligible line, instead marking it with a plain-text `" <=="` suffix. Threaded a new `no_markup: bool` parameter through the render call chain (`common.rs`'s `render_task_highlighting_next_leaf`/`render_subtask_as_root_highlighting_next_leaf`/`render_node_as_root_highlighting_next_leaf`/`render_subtask_highlighting_next_leaf`/`push_node_line`, and `task.rs`'s `run_next`/`render_resolved`); `next_n_tasks`/`next_task` (a separate public API not wired to this flag) keeps its unconditional bolding behavior unchanged. Renamed `next_bold_highlighting.rs` to `next_eligibility.rs` (already about eligibility, not bolding display), refactored its tests to use `--no-markup` for simpler plain-text assertions, and kept exactly one dedicated test (`bolds_the_next_eligible_line_by_default`) covering the default ANSI-bold rendering. All 885 tests pass; GUI target still builds.

- [x] Milestones: ETA / time estimation.
  The MILESTONE special marker is parsed (divides tasks into milestone groups) and syntax-highlighted, but there's no `agile when` command,
  no average-time-per-task estimation, and no task-weight system (subtask weight = 1/nesting-level, used only for ETA math) implemented at all.
  - [x] Implement `agile when --velocity` first: compute and print current velocity estimate as a standalone subcommand output (later extensible with error margins)
  - [x] improvements to agile when:
    - [x] `last -N`
    - [x] supports subtasks with weighting correctly
  - [x] `agile history` Show done tasks with their completion date, if possible, otherwise `unknown`:
    ```bash
    agile history
    2024-04-23 - [x] foo
    2024-04-22   - [x] bar
    2024-04-23 - [-] baz
    ```

- [x] History Cache: to prepare for upcoming features build a cached history of tasks
  one entry per commit. Store:
  - commit hash
  - commit date
  - open tasks count (top level tasks)
  - open tasks weights
  - done tasks count (top level tasks)
  - done tasks weights
  History cache is human + machine readable (json)
  - [x] update & invalidation strategy: When commit hashes change (history changed, rebase etc.) --> entry and subsequent entries are invalidated
  - [x] when new commit: Append data for the new commit

- [x] current commands actually use cache
  - [x] --velocity
  - [x] history
    - [x] new dedicated history cache

- [x] to-do vs total plot: Over time show total and completed tasks by weight (until a given milestone)

- [x] sample script mode for dir with messy "total" tasks - number of total tasks globaly increases, but with significant noise
- [x] sample script mode for dir with messy "done" tasks
- [x] sample script mode for dir with messy "done" + "total" tasks

- [x] trendlines in plot - basic linear
  - [x] basics
  - [x] improved legend
  - [x] testing script
  - [x] proper date legend

- [x] perf / cache overhaul
  - [x] retain only lifecycle cache
    stores:
    - Each task and subtask with a unique ID
    - parent if applicable (sub tasks only)
    - all transitions of that task with
    - .. commit hash
    - .. date
    - transitions are any movements to the following states:
    - .. (re-) open
    - .. done
    - .. cancelled
    - .. deleted (task removed from list)
    - .. change of rank (of parent task) (store previous and new rank)
  - [x] in lifecycle cache also store milestones:
    - stores all transitions of that milestone:
    - .. change of rank (the rank of a milestone is the rank of the task just before the milestone)

- [x] rebuild "to-do vs total" plot on top of the lifecycle cache
  rough algorithm (to review before implementing):
  - for the target milestone, find its current rank R (position of the task just before it); this rank is treated as fixed for the whole plot, no milestone rank-history replay needed
  - build the list of commits from the lifecycle cache's commit_chain (oldest -> newest)
  - for each entity (task/subtask), replay its transitions in commit order to build status-at-commit (todo / done / cancelled, updated by Done / Cancelled / Reopened) and, for top-level tasks, rank-at-commit (updated by RankChanged; subtasks inherit their top-level ancestor's rank)
  - for each commit in the chain, in order, determine in-scope entities: top-level tasks whose rank-at-this-commit is less than R (plus their subtasks); if fewer than R top-level tasks existed at that commit, treat the milestone as being after all of them, so all existing top-level tasks (and their subtasks) are in scope; skip entities not yet seen, or already deleted, at this commit (a deleted entity counts in neither total nor done from its deletion commit onward)
  - sum weight_for_depth(depth) over in-scope entities for total_weight / total_count
  - sum the same over in-scope entities whose status-at-this-commit is done/cancelled for done_weight / done_count
  - emit a TodoDonePlotPoint with the commit date and those four numbers
  - append one final point for the uncommitted worktree state, reusing the existing "includes uncommitted worktree state as latest" behavior
  - open question: cost — this replays full history on every plot request; may need to memoize per-commit scope/status snapshots in the cache instead of recomputing each time
  - no separate plot-points cache for now; recompute from the state (lifecycle) cache each time

- [x] `agile when --plot` defaults `--next` to `1` (the next milestone) when not provided, instead of requiring the flag

- [x] `agile when --data` mode: outputs the raw plot data as a table (task counts only, no weights or trend line data)

- [x] installation improvements:
  - [x] packaging for deb
  - [x] testing of DEB packaging setup (smoke tests to ensure packages are always correct)
  - [x] packaging for rpm
  - [x] testing of RPM packaging setup (smoke tests to ensure packages are always correct)

- [x] improved installation & launch procedure for GUI
  - [x] normally installed with packages like other bins
  - [x] one click launch to view
    Options:
    - [-] #OPT native build
    - [x] #OPT keep browser architecture, but add some form of launcher script
      - [x] launcher script
        - [x] move launch/stop logic into Rust (not the bash wrapper) so it's unit-testable per project TDD rules
        - [x] on launch, open the system default browser at the server's URL automatically
      - [x] handles port in use
        - [-] add a `GET /healthz` endpoint on the GUI server, used to distinguish "our instance already running on this port" from "some unrelated process squatting the port"
        - [x] if the preferred port is taken by an unrelated process (health check fails), fall back to binding an OS-assigned ephemeral port (bind to `:0`) instead of erroring out
      - [x] handles server already running
        - [x] maintain a lock file (e.g. `$XDG_RUNTIME_DIR/mdagile-gui.lock`, falling back to `/tmp/mdagile-gui-$UID.lock`) storing the server's PID and actual bound port
        - [x] on launch, if the lock file points to a live, healthy instance, just open the browser at its recorded URL instead of starting a second server
        - [x] on stale lock (dead PID, or failed health check), remove it and start normally
      - [x] desktop icon shipped
        - [x] add `mdagile-gui.desktop` (`Exec=agilegui`) to the deb/rpm packages so it shows up in the app menu/launcher
        - [x] add a second `mdagile-gui-stop.desktop` (`Exec=agilegui stop`) entry so the server can also be stopped from the app menu, not just the terminal
      - [x] server can be closed by user
        - [x] add `agilegui stop` CLI subcommand: reads the lock file, requests shutdown (e.g. `POST /shutdown`), falling back to a process signal if unresponsive, then removes the lock file
        - [x] add a "≡ menu → Close" option inside the GUI itself that calls the same shutdown endpoint
        - [x] note: browsers only allow scripted `window.close()` on tabs opened via `window.open()`, so a normally-navigated tab likely can't be force-closed by JS — after shutdown, show a "server stopped, you can close this tab" message instead of assuming the tab closes itself
  - [x] Get rid of MDAGILE_WORKDIR requirement, e.g. via settings file:
    - [x] allow selecting work dir in the GUI
    - [x] remember selection and previous selections
    - [x] reopen project by default

- [x] investigate edge case: Two properties define subtasks with order!
  - [x] compatible (prop a "1 impl", "3 test" --  prop b: "2 review")
    --> works wonderfully. Order can be assembled from subtasks of multiple properties!
  - [x] incompatible (prop a "1 impl", "2 test" --  prop b: "2 review")
    --> case is well defined: Duplicate order number error
    OK no further actions

- [x] investigate: Placement of properties, e.g. in body of task - recognized or not?
  no, currently not recognized

- [x] #bug agile when --plot --next 1 should show next *incomplete* milestone, not first milestone. Seems to do the latter

- [x] ctd
  - [x] output ETA

- [x] #bug `agile when --velocity` defaulted to a 90-day trailing window while `agile when --plot`/bare `agile when` (ETA) always fit trend lines over the whole project history, so the two features silently disagreed on "current" velocity/creep. Dropped the default 90-day window: `--velocity` now uses full history unless `--last N` is given explicitly.

- [x] `agile when --velocity` now scopes to the next milestone (or `--next N`) exactly like `--plot`, deriving velocity/creep as the slope of the very same trend lines instead of a separate whole-project regression; errors clearly when there's no future milestone to scope to.

- [x] `agile when --plot` now prints the fitted total/done trend-line equations (`<intercept> + <slope>/week * x`, with `x` defined as weeks since the plot's anchor date, matching `--velocity`'s weight/week unit), so the cut-off and slope values behind the chart and ETA are transparent instead of only implied by the drawn lines.

- [x] `agile when --data` now shows both task counts and task weights (Total/Done + Total Wt/Done Wt columns) for each historical data point, instead of counts only.

- [x] renamed quantity-bearing variables in `eta/mod.rs` (task weights, counts, velocity/creep, slope/intercept) to carry their unit as a suffix (`_t`, `_wt`, `_wtpd`, `_wtpw`); documented the convention in doc/architecture.md.

- [x] holy cow -- fixed damn bug in chart plots!
  Cause: sonnet picked up a bug from a library, duplicated it in our code. (when lines defined by two points are rendered, the lib incorrectly applies clipping of trend line endpoints to the graph canvas -- this obviously leads to incorrect lines!)

- [x] renamed `--fit` to `--extra <FACTOR>` (default `1.3`): now always multiplies the plotted x-axis range to extend the chart past the last data point (replacing the old fixed `+range/3` extension and the on/off fit toggle); the y-axis always stretches to include the trend lines within that window.

- [x] wrote up the `textplots` line-clipping bug as an issue report (`../demo_clipping_bug/ISSUE.md`) and a minimal standalone Cargo demo project (`../demo_clipping_bug/`) reproducing it: a single slope-1 line segment renders correctly when both endpoints are within the fixed y-range, but gets silently flattened to the wrong slope when one endpoint lies outside it (each endpoint is pixel-clamped independently instead of the line being clipped).

- [x] remove: md.agile/crates/cli/examples/braille_line.rs:1:1

- [x] extensions to testing script
  - [x] edge case scenarios,
    - [x] e.g. no convergence
    - [-] other milestone than latest
    - [-] done milestone
    - [x] second milestone
      - [x] impl
      - [x] #bug milestone rank 2 does not exist??

- [x] Prepared `trend.rs`'s architecture to accommodate alternative trend-fitting algorithms (e.g. a future recency-weighted fit) without touching any consumer: extracted the previous single hard-coded fit into a `TrendFitAlgorithm` enum (`OrdinaryLeastSquares` default variant, plus a `Dummy` placeholder that always returns `None`) with a `fit()` method; `compute_milestone_trends(plot)` keeps its existing signature (defaulting to OLS) while a new `compute_milestone_trends_with(plot, algorithm)` lets any future call site pick a different algorithm. `LinearTrend` itself (anchor point + slope) is unchanged, per the assumption that all fits remain linear. Added `trend_tests.rs` covering the OLS default, the two-point minimum, and the dummy algorithm. All 849 tests pass; GUI target still builds.

- [x] Implemented the recency-weighted trend-fitting algorithm (`TrendFitAlgorithm::RecencyWeighted`) and made it the default: for line fitting only, points are first deduplicated to the last point recorded per calendar day (so a day with many commits doesn't outweigh a quiet day), then fit via weighted least squares where each deduped point's weight is its rank among them (oldest = 1, newest = N) — more recent days pull the line harder. `LinearTrend` itself is unchanged (still anchor + slope); `compute_milestone_trends_with`/`TrendFitAlgorithm` is now `pub` and threaded through every consumer (`eta_math`, `velocity`, `chart_terminal`, `chart_html`, `report`). Added two new `agile when` flags: `--fit-algo-linear` (plain unweighted OLS, the previous default) and `--fit-algo-recent` (explicit recency-weighted, same as the new default); both conflict with each other and with `--data`. Removed the now-unused `compute_milestone_trends` default-algorithm wrapper. Updated 4 `--velocity` acceptance tests whose expected numbers changed under the new default algorithm (with comments explaining the new expected values), and added `trend_tests.rs` coverage for the default, the per-day dedup, the two-point minimum, and the recency-weighting-vs-OLS slope difference. All 852 tests pass; GUI target still builds; `agile check` passes.

- [x] trendlines in plot - recency weighted linear


- [x] non-terminal plots
  - [-] SVG
  - [x] html

- [x] "velocity" is the slope of the (weighted) linear trend

- [x] more aggressive recency weighted algorithm

- [x] made the exponential-decay recency-weighted algorithm the new default `agile when` trend fit (was linear-rank `RecencyWeighted`); `--fit-algo-linear` and `--fit-algo-recent` remain selectable to opt back into OLS or the linear-rank fit respectively. Updated acceptance tests whose expected velocity numbers changed under the new default, with comments explaining the new values.

- [x] #bug fix behavior of `--last` N with `--plot`
- [x] #bug `agile task done`/GUI board could complete a task assigned to someone else: `agile task done`/`mark_node_done` never ran the E013 "unauthorized completion" check (only "incomplete children"/E010/E015), unlike the git-diff-based `agile check`. Added `rules::check_completable`'s E013 half (`check_authorized_completable`, reusing `unauthorized_completion::{assignment_names, authorized_users}`) and threaded a `ResolvedIdentity` through it, `mark_node_done`, and `agile task done`'s new `--as USER` flag (mirroring `next`/`list`). Added `checker::resolve_task_done_identity`, which — unlike `resolve_cli_identity` used by `--mine` — never hard-fails when no git identity can be determined; it resolves to `Unrecognized` instead, so unassigned tasks stay completable while assigned ones require a real match. The GUI's `mark_task_done` now resolves the live git identity of the project root the same way and passes it through, so the board is subject to the exact same authorization check as the CLI. Added unit tests in `task_tests.rs` and acceptance tests in `task/done.rs` (assigned-to-someone-else refusal, assignee success, `--as` override, unassigned-outside-git success). All 900 tests pass; GUI web target still builds.

- [x] #bug GUI board snackbar showed the raw `ServerFnError` `Display` output for a failed `mark_task_done`/`mark_task_undone`/`switch_project` call, prefixed with noisy wrapper text (`"error running server function: ... (details: ...)"`) around the already-human-readable message. Added a `format_server_error` helper in `main.rs` that extracts the plain `message` from the `ServerFnError::ServerError` variant (which is what every server fn's own error path produces via `ServerFnError::new(...)`), falling back to the full `Display` output for the rarer non-`ServerError` variants (network/(de)serialization failures) that don't carry a separate plain message. Used at all three snackbar call sites. Added unit tests in `main_tests.rs`. All 902 tests pass; GUI web target still builds.

- [x] count top level tasks not subtasks in agile when: `agile when --plot`'s stats line and `--data` table displayed subtask-inclusive task counts (`total_count_t`/`done_count_t`). Added `total_top_level_t`/`done_top_level_t` fields to `TodoDonePlotPoint`, counted alongside (not instead of) the existing subtask-inclusive counts in both `lifecycle_cache::todo_done_timeline` (historical points, tracked via `EntityTimeline::depth == 1`) and `plot_data::worktree_plot_point` (live worktree point). Switched the two user-facing displays (`chart_common::render_plot_stats`, `data_dump::render_todo_done_data`) to the new top-level-only counts; `total_count_t`/`done_count_t` are retained for internal/weight-adjacent use. Added a differentiating unit test case (top-level counts 2/1 vs. subtask-inclusive 3/2) to `data_dump_tests.rs`, and top-level-count assertions to `lifecycle_cache::tests::todo_done_timeline_tracks_completion_over_commits_scoped_to_milestone`. All 902 tests pass; GUI web target still builds.

- [x] add a percentage of tasks done and percentage of weight done output to the report underneath the graphs: added a `percentage(done, total) -> f64` helper (returns `0.0` when `total` is zero, so an empty-scope milestone doesn't divide by zero) and two new lines — "tasks done: N%" (using the top-level task counts from the previous entry) and "weight done: N%" — to `chart_common::render_plot_stats`, which both the terminal report (`chart_terminal::render_todo_done_plot`) and the HTML report (`chart_html`, inside its `<pre>{stats}</pre>` block) already call for their "underneath the graphs" stats section, so both surfaces picked up the new percentages with no separate changes needed. Added unit tests in `chart_common_tests.rs` (normal case and the zero-total edge case) and percentage assertions to the existing `when.rs` acceptance tests that already checked this stats line. All 903 tests pass; GUI web target still builds.

- [x] #bug the app menu button in the GUI (`AppMenu` in `main.rs`) overlaid task cards drifting underneath it in the same corner, which looked visually cluttered. Added a `.app-menu-fade` element behind the button (same solid background color as the page, hex f5eedd) that's wider/taller than the button itself and fades to transparent via a `linear-gradient(to left, hex f5eedd 50%, transparent)`, so cards passing underneath fade out before reaching the button rather than visually clashing with it. Purely CSS/markup (`style.css` + a new `div` in `AppMenu`'s `rsx!`); no new unit tests needed. All 903 tests still pass; GUI web target still builds.

- [x] #bug the `.app-menu`'s `z-index: 3000` (from the fade fix above) placed it above `.modal-backdrop`/`.modal-content` (z-index 1000/implicit) and `.snackbar` (2000), so an opened task modal was drawn underneath the menu button/fade instead of on top of it. Lowered `.app-menu` to `z-index: 100`, restoring the intended stacking order end-to-end: task card < `.app-menu-fade` (0, relative to the menu) < `.app-menu-button` (1, relative to the menu) < modal backdrops/snackbar (1000+) < `.switch-project-overlay` (4000). Purely a z-index/CSS change; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] #bug the `.app-menu`'s `z-index: 100` (from the fix above) tied with `TaskCard`'s dynamic "front" z-index (`z_index: 100` in `main.rs`, applied when a card is hovered/dragged to the front — see `current_front`/`front_index`), and since cards render after `AppMenu` in the DOM, an equal z-index let the raised card win the tie and cover the menu button/fade. Raised `.app-menu` to `z-index: 500`, comfortably above any front-raised card's `100` while staying below modal backdrops/modals (1000+), so a hovered/dragged card can never appear above the menu's background element. Purely a z-index/CSS change; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] Implemented `agile milestones` (alias `milestone`): a git-independent current-state milestone command, split from `agile when`'s time-estimation-only responsibility per the updated README.vision.md. Bare `agile milestones` lists every *future* milestone (those after the first incomplete top-level task) in backlog order, ranked from 1, with done/total weighted counts and a floored percentage (`100%` only once fully done); `--count` swaps to top-level task counts instead of weight; `--next <rank>` shows a detail breakdown (both task-count and weight to-do/done/percentage) for one future milestone instead of the list, and errors (exit 1) for an out-of-range rank. Prints "no milestones" when there are no future milestones. New modules: `eta::milestone_stats` (span accumulation: top-level task=1 weight, subtask depth n => 1/n, reset at each milestone marker, only emitted once the span has been reached "in the future") and `eta::milestone_report` (list/detail text rendering + weight-formatting helper), wired up via `Command::Milestones` in `crates/cli/src/cli/mod.rs` and `subcommands::milestones::run`. Added unit tests for both new `eta` modules and an acceptance test suite (`tests/acceptance/milestones.rs`) covering the list, `--count`, `--next` detail, out-of-range errors, the `milestone` alias, reached-milestone skipping, and the `--next`/`--count` conflict. All 928 tests pass; GUI web target still builds.

- [x] code review follow-up: `eta::milestone_stats` had re-implemented the "future milestone" boundary detection (closed-status/subtree-complete checks and the file-walking loop tracking the first incomplete task) that already existed in `eta::report`'s `future_milestone_names`, instead of reusing it. Extracted a shared `report::walk_milestone_boundaries(root, on_task, on_milestone)` that both `future_milestone_names` (used by `agile when`) and `collect_future_milestone_stats` (used by `agile milestones`) now call, so there's exactly one definition of "future" for both commands. No behavior change; full suite (928 tests) still passes.

- [x] `agile milestones`' list output now pads its rank, name, and done-count columns to the widest value actually present in that particular report (rather than a fixed width), so columns stay aligned regardless of how many digits a rank/count needs. Milestone names longer than 20 characters are shortened with a trailing `…` so a single long name can no longer throw off the alignment of every other row. Updated `eta::milestone_report`'s rendering, its unit tests (new coverage for multi-row width computation and name truncation), the acceptance tests' hardcoded expected output, and README.md/README.vision.md's examples/description accordingly. All 933 tests pass.

- [x] rounded `agile milestones`' weight output (`format_weight`) to at most 1 decimal place instead of 2 (e.g. `23.333...` -> `23.3` rather than `23.33`), and added padding for the total and percentage columns as well (in addition to the previous rank/name/done padding), so every column lines up across all rows regardless of digit count in any of them. Updated unit tests (`format_weight`, list-padding tests) and the acceptance/README/vision-doc examples accordingly. All 934 tests pass.

- [x] doubled `agile milestones`' list name-truncation limit (`MAX_NAME_LEN`) from 20 to 40 characters, giving milestone names roughly twice as much room before being shortened with a trailing `…`. Updated the truncation acceptance/unit test expectations and README.md/README.vision.md's "longer than N characters" wording accordingly. All 934 tests pass.

- [x] Implemented `agile when --next <rank>` detail mode: renders the milestone name, ETA span, ETA date, and the full task-count and weight breakdown (tasks since last milestone, tasks to do/done/percentage, and weight to do/done/percentage) per README.vision.md. Reuses `milestone_stats_for_rank` for span stats and `build_todo_done_plot`/`eta_for_plot` for ETA projection. Errors (exit code 1) when run outside a git repository or with an out-of-range milestone rank. Added unit tests in `crates/cli/src/eta/report_tests.rs` and acceptance tests in `crates/cli/tests/acceptance/when.rs`. All 939 tests pass; GUI web target builds.

- [x] ETA continued
  - [x] Add `agile milestone` / `agile milestones` listing command (current-state only: rank, name, done/total counts, percentage) with `--next` filtering semantics (future milestones = after first incomplete task)
    - [x] `milestone(s)` is a separate subcommand from `when`: `milestones` reports current-state listing/counts/percentages only (no estimation); `when` handles all estimation (ETA, ETA date, velocity). README.vision.md updated accordingly.
    - [x] the `milstones` mention was just a typo, no CLI compatibility/alias needed
  - [x] Add `agile when` list mode aligned to vision: ETA output for all milestones in backlog order, with unit thresholds `< 8 weeks => weeks`, `>= 3 years => years`, otherwise months
  - [x] Add `agile when --next <rank>` detail mode (milestone name, next/total rank, ETA + ETA date, tasks-since-previous-milestone counts with todo/done split)
  - [x] Decide unresolved `agile when` behavior for edge-cases not fully specified in vision (no milestones, no git history/velocity, zero velocity, reached milestones visibility, cancelled-task handling, output/exit semantics)
    - [x] no milestones: print "no milestones" exit 0
    - [x] no git history / not a git repo: print "no history, can not compute velocity data" exit 1
    - [x] zero velocity: No special handling
    - [-] ?
    - [x] cancelled tasks: count as neither "total" nor "done" (are removed from "total")
    - [-] ?
    - [x] reached (past) milestones: `agile milestones` only ever shows future ones (no boolean flag) — decided and implemented; `agile when`'s own list mode still needs to confirm/align with this
  - [x] Add milestone validation rule(s): enforce project-wide unique milestone names (and keep parser/validation behavior aligned with README.vision.md milestone requirements)
  - [x] Implement ETA domain module (`eta`) with weighted milestone stats per span and remaining-work math (task=1, subtask depth n => 1/n), reusable by both list and detail modes
  - [-] Implement vision-aligned task counting for ETA that includes property-required subtasks, including short-form implied subtasks once short-forms are supported
    short forms not yet supported
  - [-] Implement velocity estimation from git history as weighted completions/day over a defined window, reusing existing git access patterns
    - [-] ? what is "a defined window" — fixed day count, whole milestone history, or something else (and does it match the `--last` window used elsewhere)?
  - [x] Add tests for `agile when`: unit tests for weight/projection math, integration tests for CLI output, and rule tests for milestone uniqueness
  - [x] Update / review CLI/help/docs for milestone and ETA commands (`milestone(s)`, `when`) and their ranking/threshold/detail semantics
  - [x] allow usage of `--last` with `agile when` (no --plot or --velocity).


#MILESTONE: Milestones & ETA

- [x] number the tasks in output of `agile task next` with their rank -- allows easier use of `task done`
- [x] `task undone` ergonomics -- how to get the addresses?
  - [x] add the command `agile task previous` (alias: prev)
    "previous    Show the last completed task by priority [aliases: prev]"
    Shows latest completed task(s). This includes the completed subtasks of partially completed tasks
    Output addresses behave just like rank addresses, but count in reverse, the latest completed task is "1", the one before that "2" etc.
  - [x] add the command `agile task undone`:
    "undone  Revert the (sub)task at ADDRESS back to todo"
    ADDRESS here is the address as provided by `.. last`

- [x] Implemented `agile task previous` (alias `prev`): the linguistic/behavioral mirror of `agile task next`, walking closed top-level tasks (any with `Done`/`Cancelled` work in them, including partially-completed ones) in reverse priority order — the most recently touched top-level task is address `1`. Prints the full subtree exactly like `agile task next` does, highlighting the last node in document order with no remaining undone descendant work. Generalized `agile task undone`'s address resolution (new `TopLevelFilter` enum in `resolve_address`) to accept this same "reverse rank" candidate set, so it can now reach whole already-fully-done top-level tasks too, not just still-open subtasks of an open parent. This addresses the `task undone` ergonomics gap noted just above.

- [x] BUG (c.f. below)

```
$ agile task next 4
[ ] Bug workflow
  [ ] @Simon: Proper definition of "Not Applicable" in new bug workflow
    [x] proposed to christine
    [x] implemented
  [ ] @Simon CSV transfer to matrix normal format <==
  [ ] Note tooltip ideas and send to Christine
```
next task should be "Proper definition of .."

- [x] #bug task eligibility: Ordered tasks with subtasks: A subtask of a later ordered task is considered eligible, even though precondition tasks are not yet done! Expected: The subtasks are only unlocked, when all previous major tasks are done
  - [x] show the ordering in the output of "agile task next"

- [x] GUI: title now contains the ordering number and property/assignment markers as literal text (matching CLI output); replace the separate order-badge/marker-pill rendering in the task card, subtask list, and task modal with unified inline highlighting of those substrings within the title text itself
- [x] GUI: extend the inline property/assignment marker highlighting from titles to task and subtask body text, self-detecting markers directly within each body line (since body text has no server-supplied marker list like titles do)

- [x] `agile task next --mine / --as [person]` should show tasks according to eligibility as before, but the numbering in front of each task should be as for the output without `--mine / --as`. Propose a name for this numbering / address! Add this to the glossary, ensure it is not conflicting with others. The background: This numbering is used to mark tasks "done". The "done" subcommand always consumes this specific address, it should not change depending on the parameters to "next"

- [x] clarify "rank" vs. "task address" terminology:
  "rank" is the same as "task address":
  - When reading a task file (or the virtual file, built from aggregating task files) from top to bottom, the first not-fully done top-level task has rank / address "1". (the hightest-prio task)
  - The next not fully top-level task has rank 2 etc.
  - for tasks that are fully done, rank is not defined (they have no rank)
  - subtask rank is given as follows:
  - a subtask of a not fully done top-level task always has a rank, regardless of whether it is to-do, done or cancelled.
  - subtask rank is simply the "hierarchical" indexing of subtasks: first subtask of first ranked task is "1.1", second subtask is "1.2" etc., recursively.
  - __rank / task address__ is what is shown by `agile task next`
  "reverse rank", i.e. "reverse address":
  - The last __partially__ done top-level task has reverse rank / reverse address "1" (the most "recently" (not in temporal sense, but as of prio!) partially completed task)
  - The previous partially / or fully done top-level task has reverse rank / reverse address "2" etc.
  - subtask reverse rank is handled analogous to subtask rank.
  - __reverse rank / reverse task address__ is what is shown by `agile task previous`
  Some consequences:
  - tasks and subtasks can potentially have both "rank" and "reverse rank"!

- [x] `agile task done [NO ADDRESS!]` should mark the next elligible (sub-) task done (the one that would have been shown with `agile task next`)
- [x] `agile task done [NO ADDRESS!] --mine` should mark my next elligible task done (the one that would have been shown with `agile task next --mine`)
- [x] `agile task done [NO ADDRESS!] --as SOMEONE` should mark someones next elligible task done (the one that would have been shown with `agile task next --as SOMEONE`)

- [x] in `agile task --help` re-order the output as follows:

current:
  list      List tasks in priority order
  next      Show the next highest-priority incomplete task(s) [aliases: show]
  done      Mark the (sub)task at ADDRESS done
  undone    Revert the (sub)task at ADDRESS back to todo
  previous  Show the most recently completed task(s) [aliases: prev]
  help      Print this message or the help of the given subcommand(s)

new:
  next      Show the next highest-priority incomplete task(s) [aliases: show]
  previous  Show the most recently completed task(s) [aliases: prev]
  done      Mark the (sub)task at ADDRESS done
  undone    Revert the (sub)task at ADDRESS back to todo
  list      List tasks in priority order
  help      Print this message or the help of the given subcommand(s)

#MILESTONE: Improved cli interface "task"

## CLI Fixes / Interface rework
- [x] task (mark) done compatibility with --mine (normal workflow, list tasks with --mine, then potentially mark done -- need this arg here too)
  currently only '--mine' alone works, can not be combined with an offset like 'agile task next --mine 3'
- [x] generally rethink and test how "task next" interacts with "task done" addresses and such
  For now:
  - detect the next eligible task with 'agile task next --mine'
  - this shows you the task, with an address, e.g. '5.3'
  - mark it done with                  'agile task done 5.3'
- [x] consider: displaying addresses next to tasks

## Misc App Menu improvements

- [x] the app menu's dropdown (`.app-menu-dropdown`, opened via the "≡" button) was a tiny cramped list, out of proportion with the rest of the GUI's modal-style dialogs. Replaced it with a full modal matching the task modal's look: `.app-menu-backdrop` (fixed, full-viewport, dark overlay, click-to-close) behind a centered `.app-menu-modal` panel (white, rounded, `×` close button top-right via `.app-menu-modal-close`, mirroring `.modal-close`). Menu items ("🔀 Switch project…", "🛑 Close") are prefixed with a suitable emoji for a quicker visual anchor, and rendered at a larger, more spaced-out size (`.app-menu-item`: `font-size: 18px`, `padding: 16px 20px`) than the old dropdown. Given `z-index: 5000` — deliberately the highest in the app (above `.switch-project-overlay`'s `4000` and the task modal's `1000`) — since the menu must be reachable and stay on top even while a task modal is already open. Purely CSS/markup; no new unit tests apply. All 903 tests still pass; GUI web target still builds.
- [x] #bug the "Switch project" sub-view opened its own separate `.switch-project-overlay`/`.switch-project-panel` overlay instead of living inside the new app menu modal, so it looked visually inconsistent with the main menu. Introduced an `AppMenuView` enum (`Main` / `SwitchProject`) as internal state on `AppMenu`, replacing the old `switching: Signal<bool>`. Renamed `SwitchProjectPanel` to `SwitchProjectView` (prop `on_close` renamed to `on_back`), stripped its own overlay/panel wrapper divs so it now renders directly inside the shared `.app-menu-modal`/`.app-menu-backdrop`, added a matching `app-menu-modal-title` ("🔀 Switch project") and a "‹ Back" button (`.app-menu-item.app-menu-back`) instead of its old standalone "Close" button. Removed the now-dead `.switch-project-overlay`/`.switch-project-panel`/`.switch-project-close` CSS rules. Purely CSS/markup and internal component-state refactor; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] gave the app menu's `.app-menu-modal` a fixed `height: 80vh` (instead of shrink-to-content), with `display: flex; flex-direction: column; overflow-y: auto` so its content scrolls if it ever exceeds that height. Also left-aligned the "Menu" title with the menu entries below it by giving `.app-menu-modal-title` a `padding-left: 20px` matching `.app-menu-item`'s own left padding. Purely CSS; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] removed the emoji prefixes ("🔀", "🛑") from the app menu's entries and the "Switch project" sub-view title, per user preference — plain text labels ("Switch project…", "Close", "Switch project") now. Purely markup; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] the "Switch project" sub-view now always shows the current project's path above the text box, as "Current project:" followed by the path on its own line (`.switch-project-current-path`, `font-size: 13px`, slightly smaller than the rest of the view), derived from the `projects` list's `is_current` entry rather than a separate query. Purely markup/CSS; no new unit tests apply. All 903 tests still pass; GUI web target still builds. Verified visually via a headless-Chrome screenshot of the running dev server.

- [x] renamed the app menu's "Close" entry to "Exit Program" for clarity (it shuts down the whole GUI server, not just the menu). Purely markup; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] added a "‹ Back" button (`.app-menu-item.app-menu-back`) at the bottom of the main menu's entry list, closing the whole app menu just like the `×` button — so every menu page (main and "Switch project") now ends with a consistent "‹ Back" action at the bottom, not just the sub-view. Purely markup; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] the "Switch project" sub-view's recent-projects list now always shows a "Recent Projects" heading (`.switch-project-recent-heading`), even when the list is empty — in which case a "(none)" placeholder (`.switch-project-recent-empty`) is shown instead of the `<ul>`. Also left-aligned that heading with the modal title/menu items via the same `padding-left: 20px` (inherited through the modal's own padding, matching `.app-menu-modal-title`). Purely markup/CSS; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] the "‹ Back" button now sits at the very bottom of the app menu modal on every page (main and "Switch project"), regardless of how much content is above it, by changing `.app-menu-back`'s `margin-top` from a fixed `16px` to `auto` — since `.app-menu-modal` is a flex column, this pushes the button all the way down instead of it just trailing directly after the last item/list. Purely CSS; no new unit tests apply. GUI web target still builds.

- [x] cleaned up the app menu / "Switch project" view's inconsistent fonts and alignment: introduced a small set of CSS custom properties on `:root` (`--menu-font-size-title/-heading/-body/-small`, `--menu-spacing-xs/-sm/-md/-lg`, `--menu-color-text/-muted/-border/-hover/-accent/-accent-hover/-error`, `--menu-radius`) and rewrote every `.app-menu-*`/`.switch-project-*` rule to reference them instead of one-off pixel values and colors, so the whole component family shares one typographic/spacing scale. Removed the leftover `padding-left: 20px` hacks (now everything left-aligns naturally as direct children of `.app-menu-modal`'s padding, with no per-element indentation overrides). Added a "Current project" label (`.switch-project-label`, small/muted) above the path, matching the "Recent Projects" heading's treatment, replacing the old inline "Current project:\n" text. Purely CSS/markup refactor, no behavior change; no new unit tests apply. All 903 tests still pass; GUI web target still builds.

- [x] #bug fixed the recent-projects list still looking weirdly indented after the design-system CSS refactor: `.switch-project-recent-item`'s `padding` had accidentally been left commented out, and `.switch-project-recent`'s default `<ul>` `padding-left` (from the browser UA stylesheet) was never reset — both fixed (`padding: 0` on the list, restored `padding: var(--menu-spacing-sm) var(--menu-spacing-md)` on each item), so recent-project entries now align flush with the rest of the view. Purely CSS; no new unit tests apply. GUI web target still builds.

- [x] renamed several overly-specific CSS classes in the app menu / "Switch project" view to generic, reusable names, since they weren't tied to anything unique about their one current usage: `.app-menu-modal-title` → `.menu-major-heading` (page title, e.g. "Menu"/"Switch project"), `.switch-project-recent-heading` → `.menu-minor-heading` (subsection heading, e.g. "Current Project"/"Recent Projects"), `.switch-project-error` → `.menu-error`, `.switch-project-recent-empty` → `.menu-empty`. Also removed the now fully unused `.switch-project-label` rule (dead since the "Current Project" heading replaced its usage). Intent: any future menu page/sub-view can reuse `.menu-major-heading`/`.menu-minor-heading`/`.menu-error`/`.menu-empty` directly instead of inventing new page-specific classes, keeping the UI visually consistent. Purely CSS/markup rename, no behavior change; no new unit tests apply. All 903 tests still pass; GUI web target still builds.


## Compatibility of Assignments with mandatory subtasks
- [x] Consider: How can mandatory subtasks be --dynamically-- assigned to people, i.e. on a case-by-case basis. Possible syntax:
  "some mandatory subtask" \@foo
  - [x] or solve by: Placement of properties, e.g. in body of task - currently not recognized --> change
  - [x] Design note: see [doc/dynamic-assignment-mandatory-subtasks.md](doc/dynamic-assignment-mandatory-subtasks.md). Chosen direction: marker after the closing quote (`"some mandatory subtask" \@foo`), keeping `raw_title` byte-exact for matching. Accept as a known, rare edge case: this reclassifies a fully-quoted custom title with trailing markers (e.g. `"ship the release" \#foo \@someone`) as `PropertyRequired`, spuriously triggering E011 if not declared by a property. Workaround: add any other unquoted word to break the full quote-wrap.
    - [x] Implemented in `parser/mod.rs`: `parse_subtask_kind` now peels off a trailing run of marker-shaped tokens (`\#foo`, `\@bar`) before checking the `"..."` quote-wrap, so e.g. `"PO review" \@alice` is still recognized as `PropertyRequired` with `raw_title == "PO review"`; the peeled-off trailing markers are parsed normally and added to the subtask's `markers` (columns re-anchored via `shift_marker_column`). Markers still embedded *inside* the quotes (e.g. `"developer \#review"`) are unaffected, since a trailing word containing `"` is never peeled. E010/E011/invalid_order matching is unaffected since `raw_title` is unchanged.
  - [x] #bug the list in md.agile/0_dummy_tasks.agile.md:1:19 currently shows a task where each subtask is not eligible to me (because assigned to alice). however "agile task next --mine" still shows the top level (unassigned) task to me. I would expect that this is not eligble.
    - [x] Fixed: `rules::is_eligible_for` is now recursive - a task/subtask with children is eligible only if at least one actionable (`Todo`) leaf descendant is eligible (own markers, or unassigned). '#OPT' leaves still count; `Done`/`Cancelled` leaves don't. A childless node still falls back to its own markers as before.

- [x] improvement of output of `agile task next`:
  - [x] make next eligible task bold
    - [x] Implemented in `cli/common.rs`: `render_task_highlighting_next_leaf`/`render_subtask_as_root_highlighting_next_leaf` walk the tree, bolding (ANSI `\x1b[1m`/`\x1b[0m`, see `formatter::BOLD`/`RESET`) the first `Todo` *leaf* (a node with no children) in document order — the concrete next actionable task, even nested under already-done siblings/ancestors.
    - [x] Bugfix: when `--mine`/`--as` is given, the bolded leaf must be one *eligible* for the resolved identity (`rules::is_eligible_for`), not just the first `Todo` leaf regardless of assignment — leaves assigned to someone else are skipped over. Without `--mine`/`--as` (no identity resolved), the old unconditional first-`Todo`-leaf bolding is unchanged. Threaded via a new `identity: Option<(&ResolvedIdentity, &Config)>` parameter through `render_task_highlighting_next_leaf`/`render_subtask_as_root_highlighting_next_leaf`/`render_node_as_root_highlighting_next_leaf`/`render_subtask_highlighting_next_leaf`/`push_node_line`.
    - [x] #bug still seems buggy! Investigate further!
    - [x] refactor some AC tests: The file content / expectation is not super obviously formatted everywhere, const variables are used in multiple tests etc.
  - [x] Show assignments and properties
    - [x] \#/\@ markers now stay inline in `Task`/`Subtask::title` (parser no longer strips them out in `parse_markers`), so they show up automatically wherever a title is rendered, including `agile task next`.
  - [x] `--full` flag, also shows task bodies
    - [x] Added `--full` to `agile task next`; when set, each (sub)task's body lines are printed indented under it (`push_body_lines` in `cli/common.rs`).
  - [x] #bug printing mandatory subtasks with the "" syntax drops appended properties and assignements in the output
  - [x] --no-col or no-markup flag: Allows all tests to ignore bolding, color etc. This does not need to be tested, but the output pollutes assertions everywhere

- [x] review expected assignment behavior, e.g. md.agile/crates/cli/tests/acceptance/task/next_eligibility.rs:376:31

- [x] Revisit the quote-adjacency escaping rule (`is_marker_quote` in `parser/mod.rs`) in more detail: today a single leading quote before `\#`/`\@` suppresses marker recognition. Consider: requiring the term to be fully quoted (`"\@alice"`) instead of just quote-adjacent; whether the existing `\\#`/`\\@` backslash-escape already makes this rule unnecessary; or using single ticks (`'`) as the literal/escaping convention instead.
  - [x] Implemented: retained exactly two escaping mechanisms — `\` before `\#`/`\@` (unchanged), and single ticks fully surrounding a term (`'\@something'`, opening AND closing tick both required — a lone tick no longer suppresses, e.g. `weird'\#feat` is a real marker). Double quotes now have no escaping effect at all (`"\@alice"`/`"\#feat"` are real markers); `"` is still used unrelatedly for the property-required-subtask quoting convention. Renamed `is_marker_quote` to `is_marker_tick` in `parser/mod.rs`; mirrored in `lsp/goto_definition.rs`. Tests updated/added in `parser/tests.rs` and `goto_definition.rs`.
  - [x] task '@foobarbazasome' '#some'
  - [x] ignore anything inside of code quotes, i.e. ``
    - [x] #bug: currently inconsistent ignore rules between the lsp and agile check, agile check recognizes insisde ticks, but lsp doesn't (it seems, maybe different versions - investigate and fix)

## More LSP features
- [x] LSP jump to tasks
  - [x] Standard LSP requests
    - [x] `textDocument/declaration` (e.g. `gD` / `Shift+F12`): jump to highest-priority open task in workspace/file
    - [x] `textDocument/implementation` (e.g. `gi` / `Ctrl+F12`): jump to my highest-priority open task (eligible to me)
  - [x] Custom workspace commands via `workspace/executeCommand`
    - [x] `mdagile.jump.highestPriorityOpen`: jump to highest-priority open task
    - [x] `mdagile.jump.highestPriorityMy`: jump to my highest-priority open task (eligible to me)
    - [x] `mdagile.jump.nextOpen`: jump to next open task after cursor position
    - [x] `mdagile.jump.previousOpen`: jump to previous open task before cursor position
    - [x] `mdagile.jump.nextMy`: jump to next open task eligible to me after cursor position
    - [x] `mdagile.jump.previousMy`: jump to previous open task eligible to me before cursor position
  - [x] All jump actions (`textDocument/declaration`/`implementation`, `mdagile.jump.*`) now consider subtasks: they jump to the actual next actionable (sub)task (mirroring `rules::find_next_actionable`/`is_next_task`, the same logic `agile task next`/`done` use — respecting `#OPT` ordering and inherited assignment eligibility), not just top-level task lines

- [x] hover
  - [x] textDocument/hover — show property definitions
    - [x] properties: Add optional help texts / descriptions to properties that can be shown on hover
      - [x] parse property "brief"
      - [x] documentation README.md for brief
      - [x] parse property "description"
      - [x] documentation README.md for description
      - [x] Show a property's configured brief, description and required subtasks when hovering over its marker
    - [x] idem '@assignments' relevant, e.g. for groups
      - [x] Show whether an assignment refers to a user or group; for groups, include their members
      - [x] Explain that assignments affect task eligibility and who may complete a task
    - [x] Show built-in behavior for special markers such as '#OPT', '#MILESTONE', and #MDAGILE
    - [-] Explain that quoted required-subtask titles are reserved for subtasks required by a property, and identify the property when possible
      don't do. Fairly complicated for the provided value. After a short while users will understand "quoted properties" come from subtasks

- [x] auto complete
  - [x] textDocument/completion — suggest properties
  - [x] textDocument/completion — suggest users
  - [x] textDocument/completion — suggest groups

- [x] brief and description for user groups
  - [x] display on hover
  - [x] display on auto-complete

- [-] LSP for the config file
  not needed

- [x] additional LSP syntax highlighting
  - [x] LSP syntax highlighting for ordered tasks (1. 2. 3. highlighted, so it's clear it's task syntax)

## LSP documentation
- [x] LSP improved IDE Integration
  - [x] Document VS Code setup (.vscode/settings.json)
  - [x] Document Vim/Neovim setup (init.lua example)
  - [x] Add LSP section to README.md
  - [-] Provide troubleshooting guide

#MILESTONE: LSP 2.0

## Auto-Git

Enable automatic synchronization of a repo via git (commit, push, pull) so
users don't have to think about it. Design plan: see
[doc/development/autogit.md](doc/development/autogit.md).

### tasks
- [x] scaffolding - no useful functionality yet!
  - [x] systemd file with script that only logs a message once per minute. Logging set up
    - [x] working postinst etc. to enable systemd service
    - [x] sample unit test setup with bats
    - [x] working, installable packages
    - [x] bats script testing integrated with `make test`
    - [x] packaging flow integrated with `make install`
  - [x] autogit file / command available
    - [x] dummy script installed with package, that prints hello world
    - [x] can log messages (same mechanism as systemd, but different log file)
      

- [x] command auto-git
  - [x] config file writing
    - [x] gobal config
      - [x] add repo
      - [x] remove repo
      - [x] global on-off
    - [x] local config
  - [x] status printing
    ... 

- [x] BUG: claude interpreted `autogit add .` as the literal general command. `.` is not handled as a path. FIX: Support a path argument (relativ and absolute), i.e. `autogit add <path>` (same for remove)

- [x] sync loop (core daemon logic, see "What it actually does - sync loop")
  - [x] re-read local + global config every cycle
  - [x] detect and skip "abnormal" git states (detached HEAD, mid-rebase/merge/cherry-pick/bisect, unborn branch, dirty/uninitialized submodules), surfaced via `autogit status`
  - [x] `git fetch`, subject to 5s git-operation timeout
  - [x] validation command runner: ordered list, per-command configurable timeout (default 120s), exit code check
  - [x] staging + commit gated on validation passing (`git add -u` default, `git add .`/`-A` if "stage untracked files" opted in)
  - [x] reconcile with fetched remote: fast-forward, else `git rebase`, else `git merge`, else Conflict Resolution
  - [x] re-run validation after reconcile, before push
  - [x] `git push` (never `--force`), subject to 5s git-operation timeout
  - [x] validation-failure notification threshold (default 5 min, configurable): log every cycle, only notify once threshold exceeded

- [x] Conflict Resolution (see design doc section)
  - [x] create timestamped backup branch (`autogit-backup/<repo>/<timestamp>`) at current HEAD on real conflicts
  - [x] stash any leftover uncommitted changes with an identifiable message
  - [x] hard-reset current branch to the fetched remote ref
  - [x] notify user (system notification + log) with recovery instructions for backup branch / stash
  - [x] backup branch retention: optional per-repo retention (in days); naming-convention-based automatic deletion, logged only (no user notification)

- [x] Commit Message Strategy
  - [x] implement Option E (bash-only keyword extraction, embedded stopword list) as the retained/default strategy
  - [x] `commit_message_template` local config plumbing for Option D style (timestamp/hostname)

- [x] logging
  - [x] weekly log rotation (deferred from scaffolding task)
  - [x] `run_logged` helper for external commands: failing commands' captured stdout/stderr (last 50 lines each) are appended to the logged error message
  - [x] per-repo error state: daemon records each repo's last sync outcome (step + message incl. captured output) under `${XDG_STATE_HOME:-~/.local/state}/autogit`; `autogit status` reports it and exits non-zero if any repo is in error
  - [x] BUG: `autogit status` claimed "auto-git: on" + "not in the global config list" warning for any unregistered repo without `.autogit.toml`. FIX: removed the per-repo `enabled` setting (and `autogit set`) — registration alone decides; unregistered repos only show "not managed by autogit"; status warnings no longer printed twice

- [x] safety guards / hardening
  - [x] shared git-operation timeout (5s) wrapper used by fetch and push
  - [x] shared validation-command timeout wrapper (per-command, default 120s)
  - [x] shared abnormal-git-state detection reused by both `autogit status` and the sync loop
  - [x] per-repo failure isolation: a git-command failure in one registered repo's sync cycle no longer crashes the whole `autogit-daemon` process (`set -e` guarded via `if ! sync_one_repo ...`), so other registered repos still get synced that cycle
  - [x] collision-safe `repo_state_key` derivation for validation-failure-threshold state: hashes the full repo path (sha256sum, truncated) instead of the previous naive `/`→`_` substitution, which could collide between distinct repo paths (e.g. `.../foo/bar_baz` and `.../foo_bar/baz`), leaking one repo's failure-notification state into another's

- [x] BUG: installed autogit user service crash-looped ("Permission denied" on `/tmp/autogit/daemon-*.log`): the package shipped a global `default.target.wants` symlink, so the daemon also ran for gdm, which created the shared `/tmp/autogit/` first. FIX: default log dir is now per-user `${XDG_STATE_HOME:-~/.local/state}/autogit/logs`; no global enable symlink is shipped — postinst enables/starts the service only for the installing user (fallback: per-user symlink), prerm disables it on removal

- [x] `autogit status` shows the systemd service's `Active:` line; if not `active (running)`, prints how to view logs (journalctl + log dir)

- [x] documentation 

- [x] BUG: after a reboot, autogit systematically failed to fetch ("Permission denied (publickey)" / "Could not read from remote repository") on every poll cycle, until a manual `systemctl restart --user autogit`. Root cause: `autogit.service` was `WantedBy=default.target`, reached before `graphical-session-pre.target` (the point at which the SSH agent/keyring publishes `SSH_AUTH_SOCK`), so the daemon forked with no/stale `SSH_AUTH_SOCK` and — since a process's environment never updates after it forks — stayed broken until restarted. FIX: unit now ordered `After=`/`Wants=`/`WantedBy=graphical-session-pre.target`; `autogit-daemon` also self-heals via a per-cycle `refresh_agent_environment()` that re-reads agent vars from `systemctl --user show-environment`, logged whenever it picks up a change; fetch/push failures that look auth-related now get an extra, secret-free diagnostic log line (remote URL scheme, SSH agent reachability/identity count, GPG agent presence) so a recurrence is immediately spottable in the log. See doc/development/autogit.md "Authentication environment and the SSH-agent startup race"

#MILESTONE: Mdagile autogit 1.0

- [x] BUG: `cargo build`/`cargo test` appeared to re-fetch the crates.io index and re-download crates on every single container invocation. Root cause: `build-container` runs via `docker compose run --rm` (a fresh, throwaway container filesystem each time), and the Docker image only bakes a partial `$CARGO_HOME/registry` cache (from the `cargo-binstall`/`dioxus-cli` install steps), not the full project dependency set — so every invocation looked like a first-ever build. FIX: added a named Docker volume (`cargo-registry-cache`) mounted at `$CARGO_HOME/registry` in `build-container`, `dev-container`, and `dev-container-no-gpu`; scoped to `registry/` only (not all of `$CARGO_HOME`) so `$CARGO_HOME/bin` (cargo-binstall, dioxus-cli) stays part of the image layer and isn't shadowed by a stale volume after an image rebuild. Verified: a fresh `--rm` container no longer shows "Updating crates.io index"/"Downloading crates", and `cargo build --offline` succeeds once the volume is warm.

- [x] split the Makefile's `test` target into standalone `test-mdagile` (cargo test suite) and `test-autogit` (bats suite) targets, with `test` depending on both so `make test` behaves unchanged

- [x] removed bats tests asserting exact log *message* wording (auth-diagnostics/self-heal log-line tests, and the "error logging: ... records ... in the log" tests in `autogit.bats`/`autogit-daemon-sync.bats`) from the autogit test suite; log *file* location/retention tests (e.g. weekly log rotation, default log dir under `XDG_STATE_HOME`) were kept since they don't assert on log content/wording. The underlying auth-diagnostics/self-heal logging feature itself is unchanged, just no longer covered by content-asserting bats tests

## Neighbor Tasks / Branch Properties / Workflows
- [x] Neighbor Tasks: 
  - [x] a `neighbortasks` config key on a `[Properties.X]` entry (see README.vision.md "Neighbor Tasks") parsed
  - [x] check rule: If key exists; requiring a specific neighbor task to exist alongside the property-carrying task/subtask.
  - [x] lsp autofix for neighbor branches
  - [x] check rule: properties requiring neighbor tasks are not allowed on top-level tasks (E020), takes precedence over the missing-neighbor-task check (E019)
  - [-] terminology: Sibling task or neighbor task?
- [x] Branch Properties
  (see README.vision.md "Branch Properties"): the pending/resolved outcome syntax was already recognized by the parser (`PropertyForm::BranchPending`/`BranchResolved`).
  - [x] config: parse `[Properties.X.branch_name]` sub-tables (`subtasks`, `subtasks_allow_cancel`, `neighbortasks`)
  - [x] check rule: task marked done while a branch property is still unresolved (E021)
  - [x] check rule: resolved branch outcome isn't declared in config (E022), deferring to E008 when the property itself is undefined
  - [x] a resolved branch's own `subtasks`/`neighbortasks` are merged on top of the base property's requirements (E010/E012/E019), only once resolved — not while pending
  - [x] branch-only `neighbortasks` also trip the top-level restriction (E020)
  - [x] check rule: a property that declares branches must always be used pending or resolved, never plainly (E023)
  - [x] lsp: autocomplete for a branching property suggests its pending form (`#name:...`), not the plain form
  - [x] BUG fix: E011 (unrequired quoted subtask) didn't merge a resolved branch's own required subtasks, only the base property's
  - [x] acceptance tests: edge cases for resolved-branch requirement merging/dedup across base and sibling properties/branches (E010/E012/E019/E021), plus a full requirement matrix for E023 (pending/resolved/cross-branch isolation/shared neighbor-task names)
  - [x] change branch property syntax from `#review...` to `#review:...` (add colon)
    - [x] code 
      - [x] parser
      - [x] checks
    - [x] documentation
  - [x] add the completed forms of branch properties to autocomplete proposals
  - [x] Quickfixes for this error situation: `Task marked done while branch property #review:... still unresolved` -- allow selecting any of the completed forms as a quickfix

- [x] Match resolved branch properties against pending markers in required subtask and neighbor task titles, including cancellation permissions, without changing other title text.

- [x] Support additional forms on resolved branch properties: a branch's optional `form` adds to the base form, with shared active-form resolution, deduplication, field checks, collision detection, validation scripts, editor completion/hover/quickfixes, completion blocking, tests and configuration documentation.

- [x] Split branch-form task completion acceptance coverage into independent rejection and success tests, each with its own setup.

- [x] Apply one test, one outcome to the recently added branch-form and required-title matching tests: separate scenario loops, sequential cases and independent validation outcomes into named tests, and document the rule in CLAUDE.md.

- [x] Branch props and neighbor tasks doc
  - [x] README.md

## Forms / Form Fields?
- [x] Forms & Fields
  (see README.vision.md "Forms & Fields")
  - [x] config: parse `[Field.X]` entries
  - [x] config: parse `[Form.X]` entries
  - [x] config: parse `form` key on `[Properties.X]`
  - [x] config: `form` references an existing `[Form.X]`
    - [x] check
  - [x] config: form's fields reference existing `[Field.X]`
    - [x] check
  - [x] config: field regex/values conflict (XOR)
    - [x] check
  - [x] config: field regex compiles
    - [x] check
  - [-] NOT A REQUIREMENT: config: field's own default passes its validation -- it is ok if defaults are invalid
  - [x] config: no duplicate fields within a form
  - [x] parser: bold `__Label:__` field lines
  - [x] parser: multiline field + `...`/`\...` escape
  - [x] check: missing required field
    - [x] quickfix
  - [x] check: malformed field label (missing space between label and value), suppresses "missing required field" for that label
  - [x] config: reject multiline `default` value for a field not marked `multiline = true`
  - [x] check: field left unfilled
    - [x] initial impl
    - [x] fire only, when task is marked done! Otherwise ignore (tasks can only be marked done, when all required fields are filled!)
    - [x] config option `default_is_valid_entry` (per `[Field.X]`): when `true`, the field's resolved default/`___` placeholder counts as a filled value and is never flagged. Defaults to `false`.
  - [x] #bug field filled feature very unreliable. Empty fields sometimes considered filled
  - [x] acceptance tests (`crates/cli/tests/acceptance/checks/e024.rs`, `e025.rs`, `e026.rs`, plus `task/done.rs` completion-gating scenarios) for E024/E025/E026, which previously only had unit test coverage
  - [x] disallow identical field "labels" within one form
  - [x] disallow two properties with forms on the same task, if two fields their field labels collide (i.e. `#propertyA` and `#propertyB` both come with a form. In both forms there is a field with label `Name` --> collision. Disallow this via a check.
  - [x] disallow identical field "ids" within one form
    already satisfied via toml directly - can not declare the same key twice
  - [-] configuration option: Field is optional. If true, field may be empty
  - [x] lsp quickfix: insert missing fields

- [x] hints for unfilled fields. Configureable helptexts, that are displayed alongside the error message in the LSP

- [x] proper multiline handling
  - [x] multiline field content empty properly flagged
  - [x] multiline fields added via quickfix: The default value is placed on a new line, consistent with validation checks
  - [x] check - multiline fields: The remainder of the line must be empty, any content must be on a new line

- [x] basic validation (selectable values)
- [x] completion suggestion for selectable values (suggest any selectable value)
- [x] show "help" on hover for fields

- [x] remove regex validation
  remove all implementation artifacts for regex validation.
  Why? Functionally fully covered by scripts. Keep only scripts and value lists

- [x] advanced validation (script)
  - [x] `agile trust` command + trust store
    decided: store lives per-user (`~/.config/mdagile/trust.json`), not in the repo, so a cloned repo can not pre-trust itself. Key = project + script path + sha256(script content); editing the script revokes trust.
    decided: untrusted script in `agile check` is an error (non-zero exit), not a skip. The error must print clear, copy-pasteable instructions (exact `agile trust` command) incl. how to create the trust entry on a CI runner.
    decided: CI strategy: `agile trust --yes` approves all pending scripts non-interactively; the untrusted-script error tells users to run it on the CI runner (before `agile check`).
    decided: trust key = project-relative script path + sha256(script content) (not the absolute project path, which differs per CI runner). Consequence: two projects with an identical script at the same relative path share trust, which is fine since the content is identical.
  - [x] define script interface (json schema)
    decided: scripts are invoked directly (must be executable, shebang) -- no interpreter-by-extension.
    convention: A successfully running script shall always return 0, but output some json indication validation passed / failed failure message and location (which field).
    This allows to distinguish "validation failed" from "script failed to execute properly".
    - [x] input
    - [x] output
  - [x] sandboxed per-task script runner
    decided: first version is portable hardening only (no shell, cleared env, cwd/path confined to project, timeout, output cap, one process per task). It does NOT block the script's own file/network access. Linux OS-level isolation (bwrap/landlock) is a possible later step.
  - [x] check: form validation script failure
  - [x] wire script validation into `agile check`
  - [x] wire script validation into lsp (on save)
    note: the LSP has no `did_save` handler / save capability yet -- needs adding. Do not run scripts on keystrokes.
  - [x] block completion until fields valid

- [x] example task #onboarding
  __Email:__ foo@something.com

- [x] review findings: form validation feature (review-recent-changes, commits fe34e71..3686efc)
  Findings of the review of the script validation feature (trust store, runner, E030/E031 check, LSP on save).
  - [x] bugs
    - [-] LSP: discard script results if the document changed while the scripts ran (stale-result race in `run_form_scripts`); add a test
      lsp/mod.rs, `run_form_scripts`: reads the text, runs the scripts (up to 10 s each) and only then writes the cache.
      If the user edits during the run, `did_change` clears the cache, then the late write puts the results back:
      old line numbers are shown on the new text.
      Fix: only store the result if the document text is still the text the scripts ran on.
      cancelled: very minor -- only affects slow scripts combined with very fast editing; the next edit or save corrects the display.
    - [x] LSP: don't swallow `spawn_blocking` join errors/panics (`unwrap_or_default`); log them
      lsp/mod.rs, `run_form_scripts`: a panic or join error in the blocking task is silently turned into "no issues".
    - [x] LSP: scripts run sequentially per task, so a save can delay diagnostics by minutes -- decide on a total time budget / parallelism / publishing partial results
      One process per task, run one after another, each with up to 10 s timeout.
      A file with 30 tasks and a slow script can delay the diagnostics by minutes.
      Design decision needed: total time budget, parallel runs, or publishing partial results.
    - [x] runner: on timeout also kill the script's child processes (own process group), not just the direct child
      form_script/mod.rs: a timeout kills only the direct child, so a script that starts its own subprocess leaves that process running.
      Fix: run the script in its own process group and kill the group.
    - [x] runner: close the gap between hashing and executing the script (execute exactly the bytes that were hashed)
      form_script/mod.rs: the script is hashed and then executed as two separate steps.
      Already noted as a known gap in the plan, but real if the file is writable by others.
      Ties in with the `trust::fingerprint` refactoring below.
    - [x] trust: make `TrustStore::save` atomic (write temp file + rename)
      trust/mod.rs: `save` is not atomic, so two concurrent `agile trust` runs can lose an entry.
    - [x] docs: state that trust only covers the script file itself, not files it imports
      trust/mod.rs: only the content of the script file is hashed. Imports and helper files the script uses are not covered; editing them does not revoke trust.
  - [x] refactoring
    - [x] split `check_form_scripts` into building the script input and mapping the verdict to issues
      checker/form_validation.rs `check_form_scripts` (about 75 lines) finds the form, builds the input, runs the script and turns the verdict into issues.
      Proposed: extract `build_script_input(node, form, form_fields)` and a verdict-to-issues function.
    - [-] extract a shared `forms_of(node, config)` (node -> property -> form -> fields) used by the form rules and the script check
      The node -> property -> form -> fields walk is repeated in 7 rules (`field_value_not_allowed`, `missing_required_field`, `field_left_unfilled`, ...) and in checker/form_validation.rs.
      Proposed: a shared iterator. Touches several rules, so check the design with the user first.
    - [x] LSP: extract `project_root(source)` (duplicated in `validate` and `run_form_scripts`)
      lsp/mod.rs: "project root = directory of the config file, else the workspace root" is written twice.
    - [x] add `TrustStore::load_default()` (store path resolution is duplicated in `agile trust` and the checker)
      cli/subcommands/trust.rs and checker/form_validation.rs both resolve the trust store path from the environment.
    - [x] add `trust::fingerprint(root, script)` (resolve + read + hash is duplicated in `agile trust` and `run_script`)
      cli/subcommands/trust.rs and form_script/mod.rs both resolve a script, read it and hash it.
      Could also close the hash-then-execute gap (see bugs).
    - [x] move trust store loading (env/IO) out of the checker; callers pass the store in
      checker/form_validation.rs `check_form_scripts_default` reads environment variables and the trust store (I/O) inside the checker.
      It belongs in the CLI/LSP layer; the checker would only keep `check_form_scripts`.
    - [x] rename `RunError::Spawn` (also used for read/wait errors) to `Io` or split it
      form_script/mod.rs: `RunError::Spawn` is also used for read and wait errors, so its message "could not start script" is wrong for them.
    - [x] rename `IssueData::FormValidationFailed.field` to `field_key` (other variants carry labels)
      rules/mod.rs: this variant holds a field key, while the other `IssueData` variants hold labels.
    - [-] optional: `FieldKey` newtype for script input/output field keys
      `ScriptInput.form`, the script path and the field keys are plain `String`s. Passing a label where a key is expected compiles fine -- exactly the bug fixed in 3686efc.
    - [-] optional: split `form_script/mod.rs` into types and runner
      form_script/mod.rs (209 lines) mixes the JSON types, the error type and the process runner. Borderline.
  - [x] tests
    - [x] cover subtask nodes, an unknown field key reported by a script, and the stale-result race
      Current gaps in the unit/acceptance tests of the validation feature.
      done: subtask nodes and unknown field key. The stale-result race test is dropped together with the cancelled race bug above.
      Also: acceptance tests e030.rs and the trust acceptance test repeat a lot of project setup (allowed by the project's independence rule, no action needed).
  - [x] design decisions to settle
    - [x] report one E031 per script per file instead of one per task
      An untrusted or failing script currently gives one E031 per task, so a file with 50 tasks shows 50 identical errors.
      Proposed: one E031 per script per file.
    - [x] docs: the script gets a minimal `PATH` (`/usr/local/bin:/usr/bin:/bin`); mention this for interpreters installed elsewhere (e.g. Homebrew)
      On macOS with Homebrew, `/usr/bin/env python3` may not be found, which shows up as E031.
    - [x] update `README.vision.md` to the decided trust key (project-relative path + content hash)
      README.vision.md still says the trust key includes the project path. Do not edit it without explicit request.

#MILESTONE: Branch Properties V1


## VS Code Extension

A dedicated `mdagile` VS Code extension, replacing the generic-LSP-client
workaround in `doc/installation/vscode.md`. A real extension is required
because a third-party generic LSP client can't register custom
`workspace/executeCommand` commands (e.g. `mdagile.jump.*`) as invokable
VS Code commands/keybindings — only an extension's own
`contributes.commands` can do that. See `doc/installation/vscode.md` and
`doc/usage/lsp_task_navigation.md` for the behaviour being wired up.

- [x] scaffolding
  - [x] new `extensions/vscode` (or similar) directory/package, independent of the `crates/` Rust workspace
  - [x] `package.json`: name, activationEvents (`onLanguage:mdagile`), `engines.vscode`
  - [x] minimal `extension.ts` using `vscode-languageclient` to spawn `agilels` and start the client
  - [x] build the extension inside the `devenv` container like everything else (Node toolchain in `docker/Dockerfile`), with a `make` target (e.g. `make test-vscode`)
    Use a separate container, use a more appropriate base image directly. add a new service in the docker-compose file. Tie the complete build process together only on make-level.
  - [x] lint/format/typecheck (`tsc --noEmit`, eslint) as part of the build
  - [x] bundle with `esbuild` so `vscode-languageclient` is included and the `.vsix` stays small; add `.vscodeignore`

- [x] workspace trust
  Running form validation scripts is already gated by mdagile's own trust store (`agile trust`, see `doc/usage/form_validation_scripts.md`), so the server never runs an untrusted script. VS Code's workspace trust is a separate layer; it matters for what the extension itself executes.
  - [x] `capabilities.untrustedWorkspaces` in `package.json`: `"limited"`, with `mdagile.serverPath` listed under `restrictedConfigurations`, so a repo's `.vscode/settings.json` can't make the extension run a binary from inside the repo (only relevant once `mdagile.serverPath` exists, see "server discovery & settings")
  - [x] `capabilities.virtualWorkspaces: false` (the server needs a real file system for config discovery and scripts)
  - [x] document that VS Code workspace trust and `agile trust` are independent; the extension never trusts scripts on the user's behalf (E031 "not trusted" already points to `agile trust`)

- [x] language registration
  - [-] `contributes.languages`: register a `mdagile` language id with the `*.agile.md` filename pattern, so users don't need `files.associations` in their own `settings.json`
    Cancelled: a file has only one language id, and registering `mdagile` would take `.agile.md` files away from `markdown` (preview, Markdown extensions). `.agile.md` stays `markdown`; no `files.associations` is needed either way.
  - [x] decide: base grammar on plain `markdown` (TextMate grammar injection) vs. a dedicated grammar, so normal Markdown editing features (preview, etc.) still work on `.agile.md` files
    Decided: no new grammar, files stay plain `markdown`; mdagile-specific highlighting comes from the server's semantic tokens.
  - [x] context key `mdagile.isTaskFile` (set by the extension for `*.agile.md` editors), so keybindings/menus can target mdagile files only via `when`; activation events `onLanguage:markdown` + `workspaceContains:**/*.agile.md` instead of the unregistered `onLanguage:mdagile`
  - [x] client `documentSelector` by file pattern (`**/*.agile.md`), not only by language id, so the LSP also attaches if the language id is plain `markdown`
  - [x] `documentSelector` also includes the config files the server tracks (`mdagile.toml`, see `CONFIG_FILE_NAMES` in `lsp/mod.rs`), since the server validates them as documents (`is_config_uri`)
  - [x] semantic tokens: the legend uses standard types (keyword/property/parameter/number) — verify in a real theme that they stay distinguishable on top of the Markdown grammar; add `contributes.semanticTokenScopes` fallbacks if not
  - [-] `configurationDefaults` for `[mdagile]` (e.g. `editor.semanticHighlighting.enabled`, `editor.quickSuggestions` so marker completion works inside markdown, where quick suggestions are off by default)
    Cancelled: there is no `mdagile` language id (files stay `markdown`), and `[markdown]` defaults would change settings for all Markdown files. Not needed anyway: the server advertises `#` and `@` as completion trigger characters, which work independent of `editor.quickSuggestions`; semantic highlighting is on by default in most themes.

- [x] server discovery & settings
  - [x] `mdagile.serverPath` setting (default: look up `agilels` on `PATH`; explicit override for custom installs)
  - [x] `mdagile.trace.server` setting for LSP protocol tracing (standard `vscode-languageclient` convention)
  - [x] friendly error message / output-channel log if `agilels` can't be found or fails to start (point at `doc/installation/install.md`); mention that VS Code launched from a desktop launcher often has a different `PATH` than the shell, and name `mdagile.serverPath`
  - [x] react to `mdagile.serverPath` changes (`onDidChangeConfiguration`, offer a restart)
  - [x] `mdagile: Restart Language Server` command (needed after a package upgrade or changing `serverPath`)
  - [x] `mdagile: Show Server Log` command (open the output channel; the server also logs to a file, see `lsp/logger.rs`)
  - [x] multi-root workspaces: one client per workspace folder, or one client with multiple roots — decide (the server currently keeps a single `root`)
    Decided: one client (one `agilels`) per workspace folder; a single opened file without folder gets one client without root.
  - [x] version handshake: warn if the installed `agilels` is older/newer than the extension supports (e.g. missing `mdagile.jump.*` commands)
    Decided: capability check (all six `mdagile.jump.*` commands must be advertised) instead of a version table; the server version is logged to the output channel.

- [x] VS Code extension: automated integration tests
  - [x] run the extension in a real headless VS Code via `@vscode/test-cli` (tests in `extensions/vscode/test/`): diagnostic for an invalid task, `nextOpen` jump, jump in both folders of a two-folder workspace
  - [x] `docker/Dockerfile.vscode` (Node + Xvfb + Electron libs) for `vscode-container`; `make test-vscode-integration` builds `agilels` in the dev image and passes it via the shared mount; part of `make test`

- [x] pin dev environment dependencies
  - [x] pin the VS Code version used by the integration tests, exact npm versions for the new test dependencies, and exact apt versions in `docker/Dockerfile.vscode`

- [x] make targets for updating the pinned dev environment (modelled on `../buckett`)
  - [x] `scripts/update/*.bash` and `make update-*` targets (`update-docker-image`, `update-debs`, `update-cargo-tools`, `update-vscode-version`, `update-containers`, `update-cargo-deps`, `update-npm-deps`, `update-all`); apt packages in `docker/Dockerfile` are now pinned too; documented in `doc/development/updating_dependencies.md`

- [x] custom commands (the actual reason for a real extension)
  - [x] `contributes.commands` entries for the six `mdagile.jump.*` actions (see `doc/usage/lsp_task_navigation.md`)
  - [x] command implementations: `vscode.commands.registerCommand` → `client.sendRequest("workspace/executeCommand", { command, arguments })`, passing current document URI (+ cursor line for `next*`/`previous*`)
  - [x] verify the server's `window/showDocument` jump end-to-end in VS Code (cursor line, reveal, focus); when there is no target the server returns `false` — show an information message (e.g. "no open task found") instead of failing silently
    Implemented: the extension shows an information message when the server returns `false`. Verified manually in the VS Code dev host by the user.
  - [x] guard the commands with `when: resourceFilename =~ /\.agile\.md$/` for palette visibility and keybindings
    Done with the context key `mdagile.isTaskFile` (palette `when` and keybindings) instead of a filename regex.
  - [x] `contributes.keybindings`: sensible defaults for the jump commands, checked for collisions with built-ins and common extensions (prefer a chord prefix); document them, allow user override as usual via `keybindings.json`
    Mirrors the Neovim config: chords `Ctrl+K` + `O`/`M`/`N`/`P`, and `Ctrl+Alt+J`/`K` for next/previous (mine); not checked for collisions.
  - [x] confirm standard `textDocument/declaration`/`implementation` (`Shift+F12`/`Ctrl+F12`) keep working out of the box (no extra wiring needed, just don't break them)
    Not verified yet: manual check in the VS Code dev host.
  - [x] optional, later: status-bar item / CodeLens for "next task"
    Both a status-bar entry and one CodeLens at the top of each task file open a quick pick of the six jumps (`mdagile.jump.pick`); setting `mdagile.codeLens.enabled`.

- [x] testing & CI
  - [x] integration tests with `@vscode/test-electron` + `@vscode/test-cli`: extension activates on a `.agile.md` file, diagnostics appear for an invalid task, a jump command moves the cursor
    Also cover: two workspace folders start two clients without "command already exists" errors (regression: the library auto-registers every server command as a VS Code command, which clashed with the `mdagile.jump.*` wrappers).

- [x] packaging & distribution
  - [x] `vsce package` → produces a `.vsix`; decide whether this also ships from `make package`/`dist/` alongside the other `mdagile-*` packages
  - [x] decide on distribution channel: VS Code Marketplace vs. Open VSX vs. manual `.vsix` install only (`code --install-extension <path>.vsix`) — keep install config-file-first / no-GUI where possible
    don't distribute via marketplace. For now only build installable packages in this repo
  - [x] decide: bundle `agilels` in a platform-specific `.vsix` (`vsce package --target`; removes the PATH problem, multiplies the build matrix) vs. requiring `mdagile-lsp` separately. Recommended first step: do not bundle, document the dependency
    don't bundle. agilels binaries are a dependency for the extension
    Ensure the extension publishes useful errors to the user when binaries are not available
  - [x] manifest metadata for any channel: `publisher`, `repository`, `license`, `icon`, `categories`, `keywords`; extension `README.md` and `CHANGELOG.md`
  - [x] versioning: tie extension version to `mdagile` release or version independently

- [x] docs
  - [x] rewrite `doc/installation/vscode.md` once the extension exists: install via `code --install-extension <id-or-vsix>`, minimal/no `settings.json` needed
  - [x] update `doc/usage/lsp_task_navigation.md` "Editor setup" section accordingly
  - [x] `doc/installation/install.md` mentions the extension; the extension README links back to it

- [x] open question: does "VSCode support" go beyond the LSP (e.g. a task-board webview)? Assumed out of scope for this milestone
  no

#MILESTONE: VSCode support


## Local release preparation (no GitHub Actions changes required)

- [x] add opt-in compatibility testing for supported Linux releases
  Create dedicated test containers for Debian 12/13, Ubuntu 22.04/24.04, Rocky Linux 10, and Fedora 43. Run the full unit, integration, and package-install smoke tests in each.
  - [x] add `make test-compat-targets`, separate from the default full-suite `make test` target
    Verify the target runs the full suite and install smoke tests for every supported container, and is not pulled into the daily default test target.

- [x] prepare Linux x86_64 release packages and the VS Code extension locally
  Produce Debian and RPM packages for direct downloads (no apt/RPM repositories), plus the standalone `.vsix`. Include `mdagile-cli`, `mdagile-lsp`, `mdagile-gui`, and `mdagile-autogit`; keep the extension as a plain `.vsix`, not a Debian/RPM package.
  - [x] choose and implement a binary build baseline that runs across Debian 12/13, Ubuntu 22.04/24.04, Rocky Linux 10, and Fedora 43
    Verify the CLI, LSP, and GUI binaries run in every supported distro container before packaging.
    Decision: release artifacts are built in an Ubuntu 22.04 container (glibc 2.35); this is now the single dev and release image (`docker/Dockerfile`); Rocky 9 dropped from the supported matrix.
  - [x] correct Linux package metadata
    Report the repository's MIT license and a real maintainer identity; remove the placeholder `noreply@example.invalid` address.
  - [x] install and smoke-test autogit from both Debian and RPM packages
    Ensure the normal install and uninstall paths include autogit for both package families.
  - [x] generate SHA-256 checksums for every package, `.vsix`, and installer asset
    Verify each locally built asset against `SHA256SUMS`.

- [x] create and test the interactive Linux release installer
  Implement `install.sh` locally before wiring it into publishing. Install the latest stable version by default, with an exact-version option. Require an interactive terminal and a non-root user; use `sudo` only for package-manager operations. Always install CLI and LSP, then prompt (default No) for GUI and autogit. If `code` is on `PATH`, also prompt to install the standalone `.vsix` into the current user's VS Code profile.
  - [x] detect supported Debian/RPM systems and verify downloaded assets against `SHA256SUMS` before installation
    Verify the script selects the correct package family, rejects unsupported systems or invalid checksums, and does not change the system when no terminal is available.
  - [x] test installer prompts, version selection, and package installation on every compatibility target
    Verify the required CLI/LSP install and each accepted optional install; confirm declined options are left uninstalled.

- [x] document GitHub Release installation and updates
  Explain direct `.deb`/`.rpm` downloads, the interactive installer, manual package-manager updates (no repositories), the standalone VS Code `.vsix` and its `agilels` dependency, and the supported distro matrix.
  - [x] verify documented commands and asset names against locally built packages and the installer
    Test the Debian, RPM, pinned-version, and VS Code install instructions in the compatibility containers.

- [x] follow-ups to the single Ubuntu 22.04 dev/release image
  - [x] verify the full `make test` (incl. VS Code integration tests) and the GUI web build on the new image
    Only `cargo test`, the autogit bats suite and `make test-compat-targets` were run after the switch.
  - [x] verify the interactive `dev-container*` services and `devenv` workflow (GUI/GPU passthrough, `rust-analyzer`, `vim`) with the new image
  - [x] run `make update-all` once and verify the adjusted update scripts (nightly bump, Ubuntu digest, apt pins, `update-containers`)
    apt pins on Ubuntu 22.04 (`jammy-updates`) may disappear faster than on Debian; re-run `make update-debs` when the image build fails on a missing version.
  - [x] recompute the test count (`cargo test -- --list`) now that the toolchain is current, and run `agile check` (E031 trust issue for `scripts/validate_email.py` at `1_tasks.agile.md:1101` is pre-existing)
  - [-] include doc tests in `make test-compat-targets` (currently only the compiled test binaries run in the distro containers)
    cancelled, not needed

- [x] Run VS Code integration tests offline in a network-disabled container, after preparing npm dependencies and the pinned VS Code online; disable AI features, telemetry, experiments and update checks in the test profile.

## GitHub Actions publishing (last)

- [x] Remove VS Code integration meta-tests and document in AGENTS.md that tests must cover product behavior, not test setup or configuration.
- [x] Fix hanging VS Code integration tests by resolving the language-server path inside the container and reporting startup failures without waiting for notification dismissal.
- [x] Ignore the GUI termination test's sleeping child fixture during normal test runs and select it explicitly when spawning the child, preserving termination coverage without two ten-second delays.
- [x] Share incremental npm dependency preparation between the VS Code test targets, reinstalling only when manifests or container inputs change or node_modules is removed.
- [x] Run make test with four concurrent Make jobs by default, honoring explicit -j settings while preserving shared prerequisites, npm locking and release sequencing.
- [x] Reuse GUI library modules from the binary to avoid duplicate compilation, and normalize Make's Docker Compose workspace path to match devenv.
- [x] Split distro compatibility checks into individual Make targets sharing package and test-binary preparation, allowing parallel execution with make -j4 -k test-compat-targets.
- [x] Document in AGENTS.md that agile check always runs as a plain host command, as an exception to the Docker-only build, test and development rules.

- [ ] automate stable GitHub Releases from version tags
  Current versioning rules are documented in `CLAUDE.md` ("Versioning"); `Cargo.toml` is the single source of truth and `make check-version` enforces legal next versions.
  The release flow is implemented: local `make release` runs pre-flight and release checks, prepares and commits the changelog, then tags and pushes atomically. The tag push starts the serialized GitHub workflow, which re-runs the checks and publishes a non-draft release without git writes. See the completed implementation tasks below for details.
  - [ ] figure out release notes (must be settled before the first release can be performed)
    Problems to solve:
    - GitHub's auto-generated notes list merged PRs/commits. This project commits directly (`(Claude) ...` prefixed commits with long bodies and verbatim prompts), so generated notes would be noisy, repetitive and unreadable for users
    - commits are not categorised (feature / fix / internal), so there is no obvious automatic changelog
    - decide the source of truth for the notes: hand-written `CHANGELOG.md` (curated per release, ties in with the version bump rules), notes derived from completed tasks in `1_tasks.agile.md`, or GitHub-generated notes with exclusions
    - decide when notes are written (during development alongside the version bump, or at release time) and how `make release` pre-flight verifies they exist for the version being released
    - the notes must be available to the workflow (e.g. read from a file in the tagged commit) and must not break the "no drafts" decision
    Decision: curated `CHANGELOG.md` (Keep a Changelog) with an `[Unreleased]` section, updated together with the version bump (rule in `CLAUDE.md`). `scripts/release-notes.sh` provides `check` (Unreleased has entries), `prepare <X.Y.Z>` (rename Unreleased to the dated version, add a fresh Unreleased) and `extract <X.Y.Z>` (notes for the GitHub release); covered by bats tests. `make check-release-notes` runs the check. The 1.0.0 notes are a hand-written initial-release summary.
    - [ ] `make release` pre-flight runs `make check-release-notes`, then `scripts/release-notes.sh prepare <version>` and commits the result before tagging
    - [ ] the workflow publishes with `gh release create --notes-file` fed by `scripts/release-notes.sh extract <version>`, and fails if the section is missing
    - [-] optionally: check that the [Unreleased] entries fit the version jump (e.g. a minor bump needs an Added entry); start with the plain non-empty check
  - [x] set the workspace version to 1.0.0
    `Cargo.toml` is currently 0.1.0; the first release must be exactly 1.0.0. Verify `agile --version`, the package file names and the `.vsix` name all show 1.0.0 (`make package-all`), and update the example version in `doc/installation/install.md` only if it no longer matches.
  - [x] add a "Versioning" section to `CLAUDE.md` with the bump rules for agents
    Spell out: `Cargo.toml` is the source of truth; compare with the last release tag (`git describe --tags --abbrev=0 --match 'v*'`); breaking -> major, addition -> minor, fix/internal -> patch; reset lower digits; bump only as much as needed relative to the last release; no tag yet means the version stays at 1.0.0 until the first release; mention `make check-version`.
  - [x] implement `scripts/check-version.sh` and `make check-version`
    Reads the workspace version from `Cargo.toml` and the last release tag from git (local tags, or fetched tags in CI). Accepts exactly: same major.minor with patch + 1; same major with minor + 1 and patch 0; major + 1 with minor 0 and patch 0. Rejects: equal to the last release (nothing new to release), lower, skipped numbers (e.g. 1.0.0 -> 1.2.0 or 1.0.3), non-zero lower digits after a higher bump (e.g. 1.2.3 -> 2.1.0), pre-release or build suffixes, malformed versions. With no previous release tag the version must be exactly 1.0.0. Exit non-zero with a message stating the last release, the current version and the allowed next versions.
    - [x] cover the accepted and rejected cases with automated tests
      One test per case (bats, with a throwaway git repo and tags): first release 1.0.0 accepted, first release other than 1.0.0 rejected, patch / minor / major bump accepted, equal version rejected, lower version rejected, skipped patch, skipped minor, skipped major, non-reset lower digits, pre-release suffix, malformed version. Verify a run against the real repo passes with the chosen version.
    - [x] check that all components report the workspace version
      Fail if any crate sets its own version instead of `version.workspace = true`, or if the built `agile --version` / package names / `.vsix` name differ from `Cargo.toml`. Note: `extensions/vscode/package.json` keeps its placeholder version (the `.vsix` is built with `--no-update-package-json`), decide whether to check that too.
  - [x] implement the release workflow and `make release`
    Design (revised: the local `make release` tags, CI does no git actions): `make release` runs the git pre-flight (`scripts/release-preflight.sh`: clean tree, on main, pushed, tag free) and all release checks locally (`make release-checks`: check-version, check-release-notes, test, smoketest-install, test-compat-targets), then `scripts/release-tag.sh`: commit the notes (`[Unreleased]` -> dated version section), create the tag `vX.Y.Z` and push both atomically. The tag push starts `.github/workflows/release.yml` (concurrency group `release`), which re-runs `make release-checks` (with `--exclude-tag` for the tag being released) and then `make release-publish` (`scripts/release-publish.sh`): `gh release create` (non-draft) with the extracted notes and all assets in `dist/`. No git writes in CI. The scripts are covered by bats tests (local bare remote and a stub `gh`).
  - [x] add a dry-run mode to the release workflow
    `make release-dry-run` starts the workflow via `workflow_dispatch` on main: it runs the same checks but skips the publish step (which only runs on a tag). Use it for the first run on GitHub.
  - [ ] verify the workflow on GitHub
    Cannot be exercised locally: first real run, docker/compose availability and permissions on the runner, that the bot may push to main (no branch protection blocking it), and that `make test` (VS Code integration under Xvfb) and `test-compat-targets` fit the runner's time and disk limits.
  - [ ] decide and document how a failed release is recovered
    With versions bumped during development there is no flag state to reset. Document what to do when CI fails after the tag is pushed (delete the tag and any draft/partial release, fix, re-tag the same version) and verify the check still accepts the same version afterwards, since the last release tag no longer exists.
    - [x] automatic recovery: `scripts/release-tag.sh` undoes the notes commit and tag if the push fails; `scripts/release-publish.sh` deletes a partial release if creation fails; `make release-retract` deletes the release and the tag (origin and local) of the Cargo.toml version
      After a failed workflow run: `make release-retract`, fix, `make release`. The notes commit stays on main and is reused (`release-notes.sh check <version>` accepts an already prepared version section), so the notes are not prepared twice. Covered by bats tests.
    - [-] document the recovery steps for maintainers (e.g. in doc/ or CLAUDE.md) including the case where `make release-retract` itself fails

- [ ] include `make check-version` in the release checks and the tag-triggered workflow
  The release target and the workflow run it before building; verify a tag whose version is not the version in `Cargo.toml` is rejected, and that a version jump rejected by the check prevents publication.
#MILESTONE: Easy installation

## CLI fixes

- [x] misc fixes to cli structure next / show / mark

## GUI 2.0
- [ ] backlog view in GUI
- [ ] create tasks from GUI
- [ ] graveyard view
- [ ] menu
  - [ ] switch / select projects

- [ ] indicator for prio 1,2,3 tasks - e.g. semi transparent book-mark like long sticky note with '#1' etc. at the bottom
- [ ] indicator for milestones

- [ ] markdown support
  - [ ] support basic markdown rendering in tasks titles & bodies (e.g. ~~crossed out~~)



#MILESTONE: GUI 2.0

- [ ] improve position of error markers. Often only at the first character on a line. Mark whole line?

### Short Forms
- [ ] Property short forms: a `short` key in a `[Properties.X]` config entry (see README.vision.md "Property Short Forms"), allowing a task to carry a lightweight marker (subtasks not required yet) while still blocking completion until the full property replaces it. Not present in the config schema at all yet.

## Archiving, multiple files
- [ ] File structure for large projects & archiving:
  - [ ] `agile init --large` — scaffold the `tasks/00_archive`, `50_current`, `60_backlog`, `80_inbox` directory structure
  - [ ] `agile archive` — move any file in `50_current`/`60_backlog` containing only completed/cancelled tasks into `00_archive`, prefixed with today's date
  - [ ] `[Archive]` config section (`archive_path`, `current_path`, `backlog_path`, `inbox_path`)

## File level Props
- [ ] Required properties per file: a file-level directive (see README.vision.md "Required Properties", `MDAGILE.file.mandatory_property=<name>`) declaring a property mandatory for every task in that file. The MDAGILE special marker is currently only recognized/highlighted as a generic token — the directive's `file.mandatory_property=X` value isn't parsed, and there's no rule enforcing it or auto-adding the property to new tasks.

## More CLI features
- [ ] Apply existing quick fixes via `agile fix` on the command line
- [ ] `agile task undone` cannot reopen an already fully-done top-level task (only a done subtask under a still-open parent) — its address only counts still-incomplete top-level tasks, same as `agile task done`, so a done top-level task is never reachable by number. Needs a dedicated way to reopen a whole completed top-level task (e.g. a separate addressing scheme/command), if that's ever wanted.
- [ ] move tasks up / down in prio list


## Events
- [ ] Think about "events" as a separate /parallel concept to tasks. Use: Appear on the board as a sort of blocker, indicating that tasks are not worked on (because the people are "blocked")
  - [ ] formulate "vision"

## Pre / Post conditions
Idea: Markers to ident. pre-condition tasks ( or conversely, tasks that have to come after the current task, post- tasks)
Markers to identify a task e.g. <<the bug fixing task>> (check to not conflict with common markdown). Then refer to it: #PRE:<<the bug fixing task>>

## Further milestone and ETA improvements

- [ ] trend algo sensitivity to data concentration: Many entries over a few days can potentially influence the fit massively compared to isolated entries. Investigate and fix e.g. with regularizing sampling as a pre-processing step.

- [ ] trendlines in plot - with uncertainty regions
  - [ ] display uncertainty
  - [ ] refuse to display ETA if uncertainty to high

- [ ] uncertainty via roll forward
- [ ] animate roll forward - illustrate uncertainty
  - [ ] params
    - [ ] window  - time in pct backwards from current that is animated
    - [ ] steps - number of steps in that window
    - [ ] time per step

- [ ] parameters for agile.md.toml to override defaults ETA algorithm parameters. NO COMMAND LINE OPTIONS TO DO THE SAME - THIS CAN ONLY BE DONE THROUGH A VERSIONED CHANGE

- [ ] `--assume-creep [creep]` `--assume-velocity [velcity]` -- override velocity  / creep for ETA calculations and plot. The fitted line is then replaced with a line that goes through the "today" point and has the respective slope. Allows e.g. to calculate ETA under the assumption of 0 further scope creep.

## Strict Checks
Think more about restriction of bad actions, e.g. sweeping tasks under the rag, marking things done for other people etc.

- [ ] disallow modification of tasks assigned to someone else

#MILESTONE: Further milestone and ETA improvements

## Other Ideas (Inbox)
- [ ] LSP action to get "ETA for task under cursor". Shown as popup window or message (configurable on the editor side)
  As a first step the estimation logic has to be generalized to allow estimating any task instead of just milestones
  Then this estimate needs to be exposed via LSP as an action. Finally, find suitable editor "outlet" for the received info

- [ ] Filter file 
  a summary file of tasks assigned or elligible to me. Generated locally, gitignored, managed by a daemon, but also editable by me.
  - I get a more focused view onto tasks only relevant to me
  - I can do all changes to tasks that I can normally make, except re-prioritizing (changing order)



#MILESTONE: Done
