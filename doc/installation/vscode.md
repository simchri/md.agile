# VS Code Setup

There's no dedicated `mdagile` VS Code extension yet, so `agilels` must be
wired up through a generic LSP client extension, e.g.
[`vscode-generic-lsp-client`](https://marketplace.visualstudio.com/items?itemName=arcanis.vscode-zipfs)-style
setup or a small custom extension. Make sure `agilels` is on `PATH` first
(see [install.md](install.md)). At minimum, the client needs to:

- Register `agilels` as the language server for `*.agile.md` files.
- Start it with `cmd: "agilels"`, `args: []`, and the workspace root as
  `rootUri`.

## Jump-to-task navigation

Once connected, `agilels`'s "jump to task" navigation actions become
available — see [doc/usage/lsp_task_navigation.md](../usage/lsp_task_navigation.md)
for what each action does.

- `Shift+F12` (**Go to Declaration**) and `Ctrl+F12` (**Go to
  Implementation**) work immediately — these are core VS Code commands
  that any language client wires up automatically once the server
  advertises `declarationProvider`/`implementationProvider`.
- The custom `mdagile.jump.*` commands are **not** visible in the Command
  Palette by default; a client extension must contribute them explicitly
  (`contributes.commands` in `package.json`) and invoke them with
  `vscode.commands.executeCommand("workbench.action.executeLspCommand", ...)`
  or, more directly, by having the extension call
  `vscode.commands.executeCommand("<command>", currentUri, currentLine)` after
  registering the command through `vscode-languageclient`'s
  `sendRequest("workspace/executeCommand", { command, arguments })`. Bind
  the resulting extension commands to keybindings via `keybindings.json`,
  e.g.:

```json
{
  "key": "ctrl+alt+n",
  "command": "mdagile.jump.nextOpen"
}
```

(the exact command IDs depend on how your chosen client extension
re-exposes them — check its docs for the naming convention it uses to proxy
`workspace/executeCommand`).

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
