# Testing

Never write meta-tests or second-level tests that assert how tests are set up
or configured. Tests should verify product behavior, not the test harness,
test settings, or test execution environment.

# Backlog validation

Always run plain `agile check` directly on the host, from the project root.
Use the installed `agile` command, not Docker, `devenv`, or `cargo run`.
This is an exception to the Docker-only rule; all other build, test, and
development commands must still run inside Docker.
