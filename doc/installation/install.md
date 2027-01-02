# Installation

1. To install the binaries (executables) and VS code extension, pick **one** of the options below. Option 1 (GitHub Release) is the easiest.
2. Then optionally, to use the language server, configure your text editor accordingly. See [neovim.md](neovim.md) or [vscode.md](vscode.md) for examples, or refer to your editor/IDE's documentation. For VS Code the bundled extension is necessary to enable all language server features.

## Option 1 - GitHub Release (Linux x86_64)

Prebuilt packages are attached to every [GitHub Release](https://github.com/simchri/md.agile/releases). You can download and install them from there manually, or run the interactive installer with:

```bash installer
(
  installer="$(mktemp)" || exit 1
  trap 'rm -f "$installer"' EXIT
  curl -fsSL https://github.com/simchri/md.agile/releases/latest/download/install.sh -o "$installer" &&
    bash "$installer"
)
```
To update to a newer version, re-run the install command.

Note: Supported distributions (x86_64 only):
- Debian 12, Debian 13, Ubuntu 22.04, Ubuntu 24.04 (`.deb`, via apt)
- Rocky Linux 10, Fedora 43 (`.rpm`, via dnf)

### Uninstall

- Debian based: `sudo apt-get remove -y mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit`
- Fedora/Rocky: `sudo dnf remove -y mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit`
- VS Code extension: `code --uninstall-extension mdagile.mdagile`

## Option 2 - Build from Source - Docker

For distributions other than those above, or for development.

Supported:
- Debian based Linux distros (Debian, Ubuntu etc.), via apt/dpkg
- Fedora/RHEL based Linux distros (Fedora, RHEL, CentOS, Rocky, AlmaLinux etc.), via dnf/yum

Prerequisites:
- Project sources available (e.g. project cloned)
- [Docker](https://docs.docker.com/engine/install/)
- [Docker Compose](https://docs.docker.com/compose/install/) (the `docker compose` plugin, v2)
- [Make](https://www.gnu.org/software/make/) (Preinstalled on must linux systems)

Installation:
From the project root directory, run: 
```
make install
```
The `install` target will create packages (e.g. *.deb/*.rpm files) for your OS and install all components (cli, gui, lsp, autogit). If you want to install only some components, instead run `make package`, then manually install only the wanted packages. Package files are in `./dist`. Run `make help` to see all available targets.

Uninstall:
- Run `make uninstall` from the project root (as the same user who ran `make install`). It removes the installed packages, including their binaries, desktop entries and autogit service symlink, via apt/dnf/yum. It also removes the VS Code extension for the current user when `code` is on `PATH`. No build or Docker is needed; user data, package configuration, project files and Docker resources are preserved.
- Optionally; Clean docker images & containers (c.f. Docker documentation)
- Optionally; remove this project directory

## Option 3 - Build from Source - On host

Supported:
- Any Linux distro supported by the rust toolchain

Prerequisites:
- Project sources available (e.g. project cloned)
- [Rust](https://rust-lang.org/tools/install/)

Installation of cli and language server:
```
cargo install --path crates/cli
```
This installs the `agile` and `agilels` binaries into `~/.cargo/bin` (the default `cargo install` location). Make sure that directory is on your `PATH` — the [rustup](https://rust-lang.org/tools/install/) installer adds it automatically for interactive installs, but double-check (e.g. `which agile`) if you used a non-interactive/custom Rust setup.

Installation of board viewer:
Currently not easily installable. Use development workflow for testing.

Uninstall:
- Remove executables via cargo `cargo uninstall mdagile`
- Optionally; remove this project directory
- Optionally; Clean rust toolchain cache / remove rust toolchain

## Language Server Integration

The steps above only make the executable files available on the host system. If you want to use the language server (the "IDE integration") for mdagile, you have to configure your IDE/editor accordingly. See:

- [neovim.md](neovim.md) — Neovim setup (server registration + jump-action keymaps)
- [vscode.md](vscode.md) — VS Code extension installation, settings and jump-action keybindings
