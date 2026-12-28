# mdagile for VS Code

VS Code support for [mdagile](https://github.com/simchri/md.agile) task files
(`*.agile.md`): diagnostics, quick fixes, completion and "jump to task"
navigation, provided by the mdagile language server `agilels`.

## Requirements

The extension does **not** bundle the language server. Install the `agilels`
executable first (package `mdagile-lsp`), see the
[installation guide](https://github.com/simchri/md.agile/blob/main/doc/installation/install.md).
If VS Code cannot find it, the extension shows an error; set
`mdagile.serverPath` to its full path in that case.

## Installation

The extension is not published on a marketplace. `make install` in the mdagile
repository installs it automatically when the `code` command is on your `PATH`.
To install it manually from the `.vsix` built by `make package-vscode`:

```
code --install-extension dist/mdagile-vscode-<version>.vsix
```

The extension version equals the mdagile release version.

## Features, settings and commands

See the [VS Code setup guide](https://github.com/simchri/md.agile/blob/main/doc/installation/vscode.md).
