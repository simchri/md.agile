# FROM rustlang/rust:nightly-trixie-slim
# ref by digest (static, ensure always get the same version)
FROM rustlang/rust@sha256:fb3c339182a7f4cf4af2ea8e0c6659141c66f4438e95a2f3bde11f74e08e8732

ARG USER
ARG UID

RUN mkdir /home/${USER}
RUN chown -R ${UID} /home/${USER}

# Pinned to 1.18.1 (not the newer 1.24.0): 1.19.0+ bundles a Cargo.lock that
# pins cargo-platform@0.3.3 (requires rustc 1.91) and vergen@10.0.3 (requires
# rustc 1.96.0), both newer than this image's pinned rustc 1.90.0-nightly.
# 1.18.1 is the latest release still locked to cargo-platform@0.3.2/vergen@9.1.0
# (rustc 1.88 each), which this toolchain satisfies. Bump this together with
# the FROM digest above if the base image's rustc is ever upgraded.
RUN cargo install cargo-binstall@1.31.0 --locked

RUN apt-get update && apt-get install --yes \
      bash=5.2.37-2+b10 \
      bats=1.11.1-1 \
      build-essential=12.12 \
      curl=8.14.1-2+deb13u7 \
      file=1:5.46-5 \
      g++ \
      git=1:2.47.3-0+deb13u1 \
      libayatana-appindicator3-dev=0.5.94-1 \
      libcanberra-gtk3-module=0.30-18 \
      libglib2.0-dev=2.84.4-3~deb13u5 \
      librsvg2-dev=2.60.0+dfsg-1+deb13u1 \
      libssl-dev=3.5.10-1~deb13u1 \
      libsqlite3-dev=3.46.1-7+deb13u2 \
      libwebkit2gtk-4.1-dev=2.54.5-1~deb13u1 \
      libxdo-dev=1:3.20160805.1-5.1 \
      libssl-dev=3.5.10-1~deb13u1 \
      make=4.4.1-2 \
      rpm=4.20.1+dfsg-3 \
      sudo=1.9.16p2-3+deb13u9 \
      vim=2:9.1.1230-2+deb13u2 \
      wget=1.25.0-2

RUN cargo binstall dioxus-cli@0.7.12

RUN rustup component add rust-analyzer
RUN rust-analyzer --version

RUN rustup component add rustfmt
RUN cargo fmt --version

RUN chown -R ${UID} /usr/local/cargo/

ENTRYPOINT ["/bin/bash"]
ENV TERM=xterm-256color

RUN useradd -m -u ${UID} ${USER}
USER ${USER}

ENV PATH="/home/${USER}/.local/bin:${PATH}"

ENV VISUAL=vim
