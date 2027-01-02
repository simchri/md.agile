# Changelog

All notable user-facing changes to md.agile. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow the rules in `CLAUDE.md` ("Versioning").

## [Unreleased]

## [1.1.0] - 2027-01-02

### Added
- `agile init` creates minimal configuration and an example task at the Git repository root, preserving existing files, and offers optional autogit setup with committed configuration.
- `make uninstall` removes installed system packages and the VS Code extension without deleting user data or project files.

### Fixed
- VS Code extension startup no longer waits for an error notification to be dismissed when the language server cannot start.

## [1.0.0] - 2027-01-01

### Added
- First release. Plain-text, version-controlled task management in `*.agile.md` files:
  - `agile` CLI: list, show, mark and edit tasks, `agile check` validation with quick fixes, milestones and ETA estimates.
  - `agilels` language server for editors, plus a VS Code extension (`.vsix`).
  - `agilegui`: GUI (served locally in the browser) with a task board and milestone plots.
  - `autogit`: automatic commits of task changes (Debian/Ubuntu `.deb` only).
- Prebuilt Linux x86_64 `.deb` and `.rpm` packages, `SHA256SUMS` and an interactive `install.sh` for Debian 12/13, Ubuntu 22.04/24.04, Rocky 10 and Fedora 43.
