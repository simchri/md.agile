# VS Code Setup

The `mdagile` VS Code extension is built into `dist/mdagile-vscode-<version>.vsix`
by `make package-vscode` (it is not published on a marketplace). `make install`
installs it automatically when the `code` command is on your `PATH`; otherwise:

```
code --install-extension dist/mdagile-vscode-<version>.vsix
```

The extension does not bundle `agilels`: install it first (see
[install.md](install.md)). If it is not found, the extension shows an error;
point the setting `mdagile.serverPath` to the executable.

Uninstall the extension with `code --uninstall-extension mdagile.mdagile`.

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

### Status bar and CodeLens

In task files a status bar entry "mdagile: Jump to task" and a CodeLens at the
top of the file open a quick pick with all six jump actions (also available as
the command `mdagile: Jump to Task...`). Each entry shows its default
keybinding. VS Code has no API to look up your actual keybindings, so if you
change them, mirror them in the setting `mdagile.jump.keyLabels` (command id →
text). `extensions/vscode/examples/keybindings.example.jsonc` lists, per
command, the `keybindings.json` entries (remove default, set yours) next to the
matching `settings.json` label to copy and edit. Set `mdagile.codeLens.enabled` to
`false` to hide the CodeLens.

### Default keybindings

They mirror the author's Neovim mapping (`<leader>gt{o,m,n,p,N,P}` and
`<C-A-j>`/`<C-A-k>`), with `Ctrl+K` standing in for `<leader>gt`. They are
only active while an `*.agile.md` file has editor focus (`when:
mdagile.isTaskFile && editorTextFocus`). In task files `Ctrl+K M`, `Ctrl+K O` and `Ctrl+K P` shadow VS Code's
"Change Language Mode", "Open Active File in New Window" and "Copy Path of
Active File" chords (still available from the Command Palette). Other
extensions are not checked. Override them as usual in
`keybindings.json`.

| Keys | Command |
|---|---|
| `Ctrl+K O` | `mdagile.jump.highestPriorityOpen` |
| `Ctrl+K M` | `mdagile.jump.highestPriorityMy` |
| `Ctrl+K N` | `mdagile.jump.nextOpen` |
| `Ctrl+K P` | `mdagile.jump.previousOpen` |
| `Ctrl+Alt+J` | `mdagile.jump.nextMy` |
| `Ctrl+Alt+K` | `mdagile.jump.previousMy` |

## Workspace trust

The `mdagile` extension (once available) works in VS Code's *Restricted Mode*
with one limitation: the `mdagile.serverPath` setting is ignored from
workspace settings until the workspace is trusted, so a repository cannot make
the extension start a program from inside the repository. User-level settings
still apply.

VS Code's workspace trust and mdagile's own trust are independent. Form
validation scripts only ever run if you approved them with `agile trust`,
regardless of whether the workspace is trusted in VS Code, and the extension
never approves scripts on your behalf (see
[form_validation_scripts.md](../usage/form_validation_scripts.md)).

The extension does not support virtual workspaces (e.g. remote repositories
opened without a local checkout); the language server needs a real file system.

## File association and keybindings

`*.agile.md` files keep VS Code's `markdown` language mode, so the Markdown
preview and all Markdown extensions continue to work; no `files.associations`
entry is needed. A file can only have one language id, so the `mdagile`
extension instead sets the context key `mdagile.isTaskFile` while an
`*.agile.md` file is the active editor. Use it in `keybindings.json` to bind
keys for mdagile files only:

```json
{
  "key": "ctrl+alt+n",
  "command": "mdagile.jump.nextOpen",
  "when": "mdagile.isTaskFile"
}
```

## Extension settings and commands

| Name | Description |
|---|---|
| `mdagile.codeLens.enabled` | Show the "Jump to task..." CodeLens at the top of `*.agile.md` files (default `true`). |
| `mdagile.jump.keyLabels` | Keybinding text shown in the "Jump to task..." quick pick, by command id (display only; keep in sync with `keybindings.json`). Default `{}`: the default keybindings are shown. |
| `mdagile.serverPath` | Path of the `agilels` executable. Empty (default): `agilels` is looked up on `PATH`. Use an absolute path for custom installs, or if VS Code is started from a desktop launcher that doesn't see your shell's `PATH`. Ignored from workspace settings until the workspace is trusted. Changing it offers a server restart. |
| `mdagile.trace.server` | `off` (default), `messages` or `verbose`: trace the LSP communication into the `mdagile` output channel. |
| `mdagile: Restart Language Server` | Restart all language servers, e.g. after upgrading mdagile. |
| `mdagile: Show Server Log` | Open the `mdagile` output channel. The server additionally logs to `agilels.log` in the system temp directory. |

One `agilels` process is started per workspace folder (multi-root workspaces),
each with its own project root. If `agilels` cannot be started, an error
message explains why and points to `mdagile.serverPath` and the installation
guide. If the installed `agilels` is too old for the extension (it lacks the
`mdagile.jump.*` commands), a warning asks you to update.
