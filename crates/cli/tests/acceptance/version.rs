use crate::helpers::run_agile;
use tempfile::tempdir;

#[test]
fn version_flag_prints_the_workspace_version() {
    // Arrange
    let project = tempdir().unwrap();

    // Act
    let out = run_agile(project.path(), &["--version"]);

    // Assert
    assert_eq!(out.status.code(), Some(0), "{out:?}");
    assert_eq!(
        String::from_utf8(out.stdout).unwrap(),
        format!("agile {}\n", env!("CARGO_PKG_VERSION"))
    );
}
