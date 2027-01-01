# Dev and release build image. Deliberately based on Ubuntu 22.04 (glibc 2.35,
# the oldest glibc among the supported distros): binaries link against the
# glibc they are built on and only run on systems with the same or newer glibc.
# Everything (dev, tests, release artifacts) is built here, so what we test is
# what we ship.
FROM ubuntu@sha256:f8094bc50f643efc04935a4bc01e4050c7e117cfaefc6653c8215aa876f7762f

ARG USER
ARG UID

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install --yes --no-install-recommends \
      bash=5.1-6ubuntu1.1 \
      build-essential=12.9ubuntu3 \
      ca-certificates=20261130ubuntu0.22.04.1 \
      curl=7.81.0-1ubuntu1.33 \
      dpkg-dev=1.21.1ubuntu2.7 \
      file=1:5.41-3ubuntu0.1 \
      git=1:2.34.1-1ubuntu1.20 \
      libcanberra-gtk3-module=0.30-10ubuntu1.22.04.1 \
      libayatana-appindicator3-dev=0.5.90-7ubuntu2 \
      libglib2.0-dev=2.72.4-0ubuntu2.11 \
      librsvg2-dev=2.52.5+dfsg-3ubuntu0.2 \
      libsqlite3-dev=3.37.2-2ubuntu0.13 \
      libssl-dev=3.0.2-0ubuntu1.31 \
      libwebkit2gtk-4.1-dev=2.50.4-0ubuntu0.22.04.1 \
      libxdo-dev=1:3.20160805.1-4 \
      make=4.3-4.1build1 \
      pkg-config=0.29.2-1ubuntu3 \
      rpm=4.17.0+dfsg1-4build1 \
      sudo=1.9.9-1ubuntu2.9 \
      vim=2:8.2.3995-1ubuntu2.38 \
      wget=1.21.2-2ubuntu1.6 \
 && rm -rf /var/lib/apt/lists/*

# bats-core: Ubuntu 22.04's apt version (1.2.1) lacks BATS_TEST_TMPDIR (needs >= 1.4).
RUN curl -fsSL https://github.com/bats-core/bats-core/archive/refs/tags/v1.11.1.tar.gz | tar -xz -C /tmp \
 && /tmp/bats-core-1.11.1/install.sh /usr/local \
 && rm -rf /tmp/bats-core-1.11.1

# Pinned nightly (bumped by scripts/update/docker_image.bash).
ENV RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/usr/local/cargo
ENV PATH="/usr/local/cargo/bin:${PATH}"
RUN curl -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --component rustfmt --component rust-analyzer --default-toolchain nightly-2027-01-01

RUN cargo install cargo-binstall@1.31.0 --locked
RUN cargo binstall -y dioxus-cli@0.7.12
RUN rustup target add wasm32-unknown-unknown
RUN rust-analyzer --version && cargo fmt --version

RUN mkdir /home/${USER} && chown -R ${UID} /home/${USER} /usr/local/cargo /usr/local/rustup

ENTRYPOINT ["/bin/bash"]
RUN useradd -m -u ${UID} ${USER} || true
USER ${USER}

ENV TERM=xterm-256color
ENV PATH="/home/${USER}/.local/bin:${PATH}"
ENV VISUAL=vim
