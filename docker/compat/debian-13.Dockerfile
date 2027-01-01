FROM debian:13-slim

# Runtime prerequisites for the prebuilt test binaries, scripts/install.sh and the release installer scenarios.
RUN apt-get update \
 && apt-get install -y --no-install-recommends bash ca-certificates curl git sudo util-linux \
 && rm -rf /var/lib/apt/lists/*
