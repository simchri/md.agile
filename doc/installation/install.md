# Installation

1. To install the binaries (executables) pick **one** of the "Options" below. Option 1 (GitHub Release) is the easiest.
2. Then optionally, to use the language server, configure your text editor accordingly. See [neovim.md](neovim.md) or [vscode.md](vscode.md) for examples, or refer to your editor/IDE's documentation.
   VS Code users can install the standalone `mdagile` extension (`.vsix`) after installing `agilels`; the extension does not bundle the language server.

## Option 1 - GitHub Release (Linux x86_64)

Prebuilt packages are attached to every [GitHub Release](https://github.com/simchri/md.agile/releases).

Supported distributions (x86_64 only):
- Debian 12, Debian 13, Ubuntu 22.04, Ubuntu 24.04 (`.deb`, via apt)
- Rocky Linux 10, Fedora 43 (`.rpm`, via dnf)

Each release contains:

| Asset | Content |
|-------|---------|
| `mdagile-cli_<version>_amd64.deb` / `mdagile-cli-<version>-1.x86_64.rpm` | `agile` command line tool |
| `mdagile-lsp_<version>_amd64.deb` / `mdagile-lsp-<version>-1.x86_64.rpm` | `agilels` language server |
| `mdagile-gui_<version>_amd64.deb` / `mdagile-gui-<version>-1.x86_64.rpm` | board viewer (GUI) |
| `mdagile-autogit_<version>_amd64.deb` / `mdagile-autogit-<version>-1.x86_64.rpm` | [autogit](../usage/autogit.md) sync daemon |
| `mdagile-vscode-<version>.vsix` | VS Code extension |
| `install.sh` | interactive installer |
| `SHA256SUMS` | checksums of all of the above |

### Interactive installer

Download and run the installer. It has to run in a terminal, as your normal user (not root); it uses `sudo` only for the package manager. It installs the CLI and the language server, and asks whether you also want the GUI, autogit and (if `code` is on your `PATH`) the VS Code extension. All downloads are verified against `SHA256SUMS` before anything is installed.

```bash installer
curl -fLO https://github.com/simchri/md.agile/releases/latest/download/install.sh
bash install.sh
```

To install an exact version instead of the latest one:

```bash installer-pinned
curl -fLO https://github.com/simchri/md.agile/releases/latest/download/install.sh
bash install.sh --version 1.0.0
```

### Manual installation: Debian / Ubuntu

Set `VERSION` to the release you want (without the leading `v`). Install only the packages you need; the CLI and the language server are the usual minimum.

```bash deb
VERSION=1.0.0
curl -fLO https://github.com/simchri/md.agile/releases/download/v$VERSION/mdagile-cli_${VERSION}_amd64.deb
curl -fLO https://github.com/simchri/md.agile/releases/download/v$VERSION/mdagile-lsp_${VERSION}_amd64.deb
curl -fLO https://github.com/simchri/md.agile/releases/download/v$VERSION/SHA256SUMS
sha256sum --check --ignore-missing SHA256SUMS
sudo apt install ./mdagile-cli_${VERSION}_amd64.deb ./mdagile-lsp_${VERSION}_amd64.deb
```

### Manual installation: Fedora / Rocky Linux

```bash rpm
VERSION=1.0.0
curl -fLO https://github.com/simchri/md.agile/releases/download/v$VERSION/mdagile-cli-${VERSION}-1.x86_64.rpm
curl -fLO https://github.com/simchri/md.agile/releases/download/v$VERSION/mdagile-lsp-${VERSION}-1.x86_64.rpm
curl -fLO https://github.com/simchri/md.agile/releases/download/v$VERSION/SHA256SUMS
sha256sum --check --ignore-missing SHA256SUMS
sudo dnf install ./mdagile-cli-${VERSION}-1.x86_64.rpm ./mdagile-lsp-${VERSION}-1.x86_64.rpm
```

### VS Code extension

The extension is a plain `.vsix` (not distributed via a marketplace) and does **not** bundle the language server: install `mdagile-lsp` (which provides `agilels`) first. See [vscode.md](vscode.md) for settings.

```bash vscode
VERSION=1.0.0
curl -fLO https://github.com/simchri/md.agile/releases/download/v$VERSION/mdagile-vscode-${VERSION}.vsix
code --install-extension mdagile-vscode-${VERSION}.vsix --force
```

### Updating

There are no apt/dnf repositories, so updates are manual: run the installer again (it installs the latest release), or download newer packages and install them with the same `apt install ./...` / `dnf install ./...` commands as above. Installing an *older* version works with the installer on Debian/Ubuntu; on Fedora/Rocky, first remove the newer packages (or use `sudo dnf downgrade ./<package>.rpm`).

### Uninstall

- Debian based: `sudo apt-get remove -y mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit`
- Fedora/Rocky: `sudo dnf remove -y mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit`
- VS Code extension: `code --uninstall-extension mdagile.mdagile`

List only the packages you installed (apt rejects unknown package names).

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
- Remove executables via your package manager, e.g. debian based distro: `sudo apt-get remove -y mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit`; fedora/rhel based distro: `sudo dnf remove -y mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit`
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

For what the language server's "jump to task" navigation actions actually do, see [doc/usage/lsp_task_navigation.md](../usage/lsp_task_navigation.md).
