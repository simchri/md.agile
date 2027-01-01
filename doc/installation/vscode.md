# VS Code Setup

This project comes with an extension for vscode. For installation instructions c.f. [doc/installation/install.md](doc/installation/install.md).

## Jump-to-task navigation

Once connected, `agilels`'s "jump to task" navigation actions become
available — see [doc/usage/lsp_task_navigation.md](../usage/lsp_task_navigation.md)
for what each action does.

- `Shift+F12` (**Go to Declaration**) and `Ctrl+F12` (**Go to
  Implementation**) work immediately — these are core VS Code commands
  that any language client wires up automatically once the server
  advertises `declarationProvider`/`implementationProvider`.
- The custom `mdagile.jump.*` commands are contributed by the `mdagile`
  extension: they appear in the Command Palette (only while an `*.agile.md`
  file is active) and have default keybindings, see below. If there is no
  matching task, an information message says so.

### Default keybindings

| Keys | Command |
|---|---|
| `Ctrl+K O` | `mdagile.jump.highestPriorityOpen` |
| `Ctrl+K M` | `mdagile.jump.highestPriorityMy` |
| `Ctrl+K N` | `mdagile.jump.nextOpen` |
| `Ctrl+K P` | `mdagile.jump.previousOpen` |
| `Ctrl+Alt+J` | `mdagile.jump.nextMy` |
| `Ctrl+Alt+K` | `mdagile.jump.previousMy` |


## Extension settings and commands

| Name | Description |
|---|---|
| `mdagile.codeLens.enabled` | Show the "Jump to task..." CodeLens at the top of `*.agile.md` files (default `true`). |
| `mdagile.jump.keyLabels` | Keybinding text shown in the "Jump to task..." quick pick, by command id (display only; keep in sync with `keybindings.json`). Default `{}`: the default keybindings are shown. |
| `mdagile.serverPath` | Path of the `agilels` executable. Empty (default): `agilels` is looked up on `PATH`. Use an absolute path for custom installs, or if VS Code is started from a desktop launcher that doesn't see your shell's `PATH`. Ignored from workspace settings until the workspace is trusted. Changing it offers a server restart. |
| `mdagile.trace.server` | `off` (default), `messages` or `verbose`: trace the LSP communication into the `mdagile` output channel. |
| `mdagile: Restart Language Server` | Restart all language servers, e.g. after upgrading mdagile. |
| `mdagile: Show Server Log` | Open the `mdagile` output channel. The server additionally logs to `agilels.log` in the system temp directory. |
