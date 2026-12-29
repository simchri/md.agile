FROM ubuntu:22.04

# Runtime prerequisites for the prebuilt test binaries and scripts/install.sh.
RUN apt-get update \
 && apt-get install -y --no-install-recommends bash ca-certificates git sudo \
 && rm -rf /var/lib/apt/lists/*
