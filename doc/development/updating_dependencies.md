# Updating the dev environment

All tools and dependencies are pinned (base image digests, apt package
versions, cargo tool versions, the VS Code test version, lock files). Each kind
of pin has a `make` target that rewrites it; the scripts live in
`scripts/update/`.

| Target | Updates |
|---|---|
| `make update-docker-image` | Rust (`docker/Dockerfile`) and Node (`docker/Dockerfile.vscode`) base image digests |
| `make update-debs` | apt package versions in both Dockerfiles (candidate versions from the pinned base image) |
| `make update-cargo-tools` | `cargo-binstall` and `dioxus-cli` versions in `docker/Dockerfile` (latest on crates.io) |
| `make update-vscode-version` | `VSCODE_VERSION` in `extensions/vscode/.vscode-test.mjs` (latest stable) |
| `make update-containers` | rebuilds the dev and VS Code images |
| `make update-cargo-deps` | `cargo update` (refreshes `Cargo.lock`) |
| `make update-npm-deps` | `npm update` plus the latest version of exactly pinned packages (refreshes `package.json` and `package-lock.json`) |
| `make update-all` | all of the above, in this order |

Afterwards: review the diff, run `make test`, then commit.

Notes:

- Run `make update-debs` after `make update-docker-image` (`update-all` does), so
  the apt versions match the new base image.
- `update-cargo-tools` takes the latest releases, which can require a newer
  rustc than the pinned image provides. If the image build fails, update the
  image first or pin an older tool version by hand.
- `update-npm-deps` leaves `@types/vscode` (must match `engines.vscode` in
  `extensions/vscode/package.json`) and `@types/node` (must match the Node major
  of the image) alone; change those deliberately.
- Transitive apt dependencies are not pinned.
