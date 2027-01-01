FROM fedora:43

# Runtime prerequisites for the prebuilt test binaries, scripts/install.sh and the release installer scenarios.
RUN dnf install -y bash ca-certificates curl git sudo util-linux util-linux-script \
 && dnf clean all
