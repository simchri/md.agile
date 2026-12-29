FROM rockylinux:9

# Runtime prerequisites for the prebuilt test binaries and scripts/install.sh.
RUN dnf install -y bash ca-certificates git sudo \
 && dnf clean all
