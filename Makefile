# Build & packaging entry points for mdagile.
#
# Everything runs inside the project's docker-compose dev image (see
# docker-compose.yml / docker/Dockerfile) so the host only needs Docker
# installed. No `devenv` wrapper is required.
#
# Targets:
#   make toolchain      - build (or rebuild) the docker dev image
#   make build-release  - release-build the cli+lsp (cargo) and the gui (dx bundle)
#   make package        - assemble mdagile-cli, mdagile-lsp, mdagile-gui, mdagile-autogit .deb/.rpm packages into dist/
#   make smoketest-install - install the built packages into disposable containers and sanity-check them
#   make test           - run test-mdagile, test-autogit, test-scripts, test-vscode and test-vscode-integration
#   make test-mdagile   - run the full cargo test suite
#   make test-compat-targets - opt-in: run the test binaries, package smoke tests, release installer scenarios and the documented install commands on every supported distro (not part of `make test`)
#   make test-autogit   - run the autogit bats suite
#   make test-scripts   - run the bats tests of the release/packaging scripts (scripts/tests)
#   make release        - run all release checks locally, then tag and push (the tag push starts the release workflow) 
#   make check-release-notes - release pre-flight: CHANGELOG.md [Unreleased] has entries
#   make check-version  - release gate: Cargo.toml version is a legal next version after the last release tag
#   make test-vscode    - typecheck, lint, format-check and build the VS Code extension
#   make test-vscode-integration - run the VS Code extension's integration tests (real VS Code, headless) against a freshly built agilels
#   make update-all    - update all pinned dev environment components (see "Dev environment update targets" below)
#   make package-vscode - build the VS Code extension .vsix into dist/
#   make package-all    - make package + make package-vscode
#   make release-installer - copy the release installer to dist/install.sh
#   make checksums      - make package-all + release-installer + write and verify dist/SHA256SUMS
#   make build-vscode   - production-bundle the VS Code extension (extensions/vscode/out)
#   make uninstall      - remove installed host packages and the VS Code extension

SHELL := bash

# docker-compose service used for all container commands. "build-container" is
# a minimal, non-interactive service (no .ssh/.gitconfig, no
# DISPLAY/GPU/sudo) so these targets only need Docker and the source tree -
# see docker-compose.yml for the interactive "dev-container*" alternatives.
COMPOSE_SERVICE ?= build-container

# docker-compose.yml requires these env vars to be set.
UID       := $(shell id -u)
USER      := $(shell whoami)
export UID USER

# Match devenv's canonical workspace path for Compose mounts and working dirs.
export PWD := $(CURDIR)

# NOTE: the dev image's ENTRYPOINT is already ["/bin/bash"], so the command
# passed to `docker compose run` becomes *arguments* to that bash, not a
# separate invocation. Passing "-c <cmd>" (without repeating "bash") makes
# bash run <cmd> directly; repeating "bash" here would make bash treat the
# literal word "bash" as a script filename to execute, which fails. Using
# "-c" rather than "-lc" avoids a login shell re-sourcing /etc/profile,
# which resets PATH and drops the image's /usr/local/cargo/bin entry.
COMPOSE_RUN := docker compose run --rm -T $(COMPOSE_SERVICE) -c

VERSION := $(shell sed -n 's/^version *= *"\(.*\)"/\1/p' Cargo.toml | head -1)

.PHONY: help release release-preflight release-tag release-publish release-retract release-checks release-dry-run toolchain build-release test test-mdagile test-autogit test-scripts check-version check-release-notes prepare-vscode-deps test-vscode test-vscode-integration test-compat-targets build-vscode package package-vscode package-all release-installer checksums clean-package detect-packaging-system install uninstall smoketest-install \
        update-docker-image update-debs update-cargo-tools update-vscode-version update-containers \
        update-cargo-deps update-npm-deps update-all

.DEFAULT_GOAL := help

## Show this help message (default target).
help:
	@echo "Available targets:"
	@awk 'BEGIN {FS = ":.*"} /^## / {desc = substr($$0, 4)} /^[a-zA-Z_-]+:/ && desc {printf "  %-16s %s\n", $$1, desc; desc = ""}' $(MAKEFILE_LIST)

## Install the toolchain: build the docker dev image (rust nightly, dioxus-cli, etc.).
toolchain:
	docker compose build $(COMPOSE_SERVICE)

## Release-build the cli+lsp binaries (cargo) and the gui web bundle (dx bundle).
build-release: toolchain
	$(COMPOSE_RUN) "set -euo pipefail && \
		cargo build --release -p mdagile && \
		cd crates/gui && dx bundle --release --platform web"

# The VS Code extension has its own Node container (service "vscode-container"
# in docker-compose.yml), separate from the Rust dev image above.
VSCODE_RUN := docker compose run --rm -T vscode-container -c
VSCODE_TEST_RUN := docker compose run --rm -T vscode-test-container -c

# All npm work happens in the same bind-mounted extensions/vscode tree (npm ci
# recreates node_modules, builds write out/), so concurrent `make -j` targets
# take turns via flock. The lock file lives in that tree (the container's /tmp is
# private) and is git-ignored.
VSCODE_LOCK := flock .make.lock -c

## Run all test suites in parallel (four Make jobs by default).
test:
	+$(MAKE) $(if $(filter -j%,$(MAKEFLAGS)),,-j4) test-mdagile test-autogit test-scripts test-vscode test-vscode-integration

## Run the full cargo test suite (unit, integration, doc tests).
test-mdagile: toolchain
	$(COMPOSE_RUN) "cargo test"

## Run the autogit bats suite.
test-autogit: toolchain
	$(COMPOSE_RUN) "bats autogit/tests"

## Run the bats tests of the release/packaging scripts (scripts/tests).
test-scripts: toolchain
	$(COMPOSE_RUN) "bats scripts/tests"

## Release gate: Cargo.toml's version must be a legal next version vs. the last vX.Y.Z tag (pass CHECK_VERSION_ARGS="--exclude-tag vX.Y.Z" when that tag already exists) and all crates must take the workspace version.
check-version:
	scripts/check-version-consistency.sh
	scripts/check-version.sh $(CHECK_VERSION_ARGS)

## Release pre-flight: CHANGELOG.md has entries under [Unreleased] (the release notes of the next release).
check-release-notes:
	scripts/release-notes.sh check $(VERSION)

## Release pre-flight (git state): clean tree, on main, pushed, tag v<version> does not exist yet.
release-preflight:
	scripts/release-preflight.sh

## Local: commit the release notes, create tag v<version> and push both (atomically). Pushing the tag starts the release workflow. Normally run through `make release`.
release-tag:
	scripts/release-tag.sh

## CI only (on the release tag): create the GitHub release with the notes and everything in dist/. No git writes. Needs `gh` authenticated (GH_TOKEN).
release-publish:
	scripts/release-publish.sh

## Undo a failed release of the Cargo.toml version: delete the GitHub release and the tag (origin and local) so the version can be released again.
release-retract:
	scripts/release-retract.sh $(VERSION)

## All release checks (run locally by `make release`, again by the workflow). Build, package and checksums happen inside test-compat-targets.
release-checks: check-version check-release-notes test smoketest-install test-compat-targets

## Release: run the git pre-flight and every check locally, then commit the notes, tag and push. The tag push starts the workflow, which re-runs the checks and publishes the GitHub release.
release: release-preflight release-checks release-tag

## Run the release workflow's checks on GitHub (workflow_dispatch on main): nothing is tagged or published.
release-dry-run:
	gh workflow run release.yml --ref main
	@echo "Dry-run workflow started: gh run watch, or see the Actions tab."

COMPAT_TARGETS := debian-12 debian-13 ubuntu-22.04 ubuntu-24.04 rocky-10 fedora-43
COMPAT_TEST_TARGETS := $(addprefix test-compat-,$(COMPAT_TARGETS))

.PHONY: prepare-compat-tests $(COMPAT_TEST_TARGETS)

## Prepare shared packages and test binaries for compatibility checks.
prepare-compat-tests: toolchain checksums
	$(COMPOSE_RUN) "scripts/build-compat-tests.sh"

## Run all distro compatibility checks (use -j4 -k for parallel checks that continue after failures).
test-compat-targets: $(COMPAT_TEST_TARGETS)
	@echo "test-compat-targets: all targets passed"

$(COMPAT_TEST_TARGETS): test-compat-%: prepare-compat-tests
	scripts/test-compat.sh $* $(VERSION)

## Install the VS Code extension's npm dependencies only when their inputs change.
prepare-vscode-deps: extensions/vscode/node_modules/.make-install

# npm ci removes node_modules, so other installs also invalidate this stamp.
extensions/vscode/node_modules/.make-install: extensions/vscode/package.json extensions/vscode/package-lock.json docker/Dockerfile.vscode docker-compose.yml Makefile
	docker compose build vscode-container
	$(VSCODE_RUN) "$(VSCODE_LOCK) 'set -euo pipefail && npm ci && touch node_modules/.make-install'"

## Typecheck, lint, format-check and build the VS Code extension (extensions/vscode).
test-vscode: prepare-vscode-deps
	$(VSCODE_RUN) "$(VSCODE_LOCK) 'set -euo pipefail && npm run check && npm run build'"

## Run the VS Code extension integration tests offline (real VS Code under Xvfb, against a debug-built agilels).
# agilels is built in the Rust dev image and reaches the Node container through
# the shared source tree mount (target/debug/agilels, same path in both).
test-vscode-integration: toolchain prepare-vscode-deps
	$(COMPOSE_RUN) "cargo build -p mdagile --bin agilels"
	docker compose build vscode-container
	$(VSCODE_RUN) "$(VSCODE_LOCK) 'set -euo pipefail && npm run prepare:test'"
	$(VSCODE_TEST_RUN) "$(VSCODE_LOCK) 'set -euo pipefail && VSCODE_TEST_OFFLINE=1 xvfb-run -a npm run test:integration'"

## Production-bundle the VS Code extension into extensions/vscode/out.
build-vscode:
	$(VSCODE_RUN) "$(VSCODE_LOCK) 'set -euo pipefail && npm ci && npm run build:production'"

## Assemble mdagile-cli, mdagile-lsp, mdagile-gui .deb/.rpm and mdagile-autogit .deb packages into dist/.
package: build-release
	$(COMPOSE_RUN) "set -euo pipefail && \
		scripts/package-deb.sh $(VERSION) && \
		scripts/package-rpm.sh $(VERSION) && \
		scripts/package-autogit-deb.sh $(VERSION)"

## Build dist/mdagile-vscode-<version>.vsix (version = mdagile release version; package.json is not edited).
package-vscode:
	mkdir -p dist
	cp LICENSE extensions/vscode/LICENSE
	$(VSCODE_RUN) "$(VSCODE_LOCK) 'set -euo pipefail && npm ci && npm run build:production && \
		npx vsce package $(VERSION) --no-update-package-json --no-dependencies \
		--out ../../dist/mdagile-vscode-$(VERSION).vsix'"

## Build all packages: package (cli, lsp, gui, autogit) and package-vscode.
package-all: package package-vscode

## Remove packaging output.
## Copy the release installer to dist/install.sh (the GitHub Release asset).
release-installer:
	install -m 755 scripts/release-install.sh dist/install.sh

## Write dist/SHA256SUMS for every release asset in dist/ and verify the assets against it.
checksums: package-all release-installer
	scripts/checksums.sh

clean-package:
	rm -rf dist

## Detect the host's (not the container's) packaging system; errors out if unsupported.
detect-packaging-system:
	@scripts/detect-packaging-system.sh check

## Install the built packages (mdagile-cli, mdagile-lsp, mdagile-gui, and — on Debian hosts — mdagile-autogit) onto the host, and the VS Code extension if `code` is on PATH.
install: package package-vscode detect-packaging-system
	@scripts/install.sh $(VERSION)

## Remove installed host packages and the VS Code extension, preserving user data and project files.
uninstall:
	@bash scripts/uninstall.sh

## Smoke-test both .deb and .rpm packages in disposable containers (real installs, no host changes; sanity-checks the binaries).
smoketest-install: package
	scripts/smoketest-install.sh debian $(VERSION)
	scripts/smoketest-install.sh rpm $(VERSION)

## ── Dev environment update targets ──────────────────────────────────────────
# Each target rewrites one kind of pin (Dockerfiles, .vscode-test.mjs, lock
# files); review the diff and run `make test` afterwards.

## Pin the Ubuntu and Node base image digests in docker/Dockerfile and Dockerfile.vscode, and bump the Rust nightly pinned in docker/Dockerfile.
update-docker-image:
	bash scripts/update/docker_image.bash

## Pin apt package versions in docker/Dockerfile and docker/Dockerfile.vscode.
update-debs:
	bash scripts/update/debs.bash

## Update pinned cargo tool versions (cargo-binstall, dioxus-cli) in docker/Dockerfile.
update-cargo-tools:
	bash scripts/update/cargo_tools.bash

## Update the pinned VS Code version used by the extension integration tests.
update-vscode-version:
	bash scripts/update/vscode_version.bash

## Rebuild the dev and VS Code docker images.
update-containers:
	docker compose build $(COMPOSE_SERVICE) vscode-container

## Run cargo update to refresh Cargo.lock.
update-cargo-deps:
	bash scripts/update/cargo_dependencies.bash

## Update the npm dependencies of the VS Code extension (package.json + package-lock.json).
update-npm-deps:
	bash scripts/update/npm_dependencies.bash

## Update all dev environment components in order.
update-all:
	$(MAKE) update-docker-image
	$(MAKE) update-debs
	$(MAKE) update-cargo-tools
	$(MAKE) update-vscode-version
	$(MAKE) update-containers
	$(MAKE) update-cargo-deps
	$(MAKE) update-npm-deps
