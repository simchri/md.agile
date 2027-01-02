use crate::helpers::{run_agile, run_check, run_task_list};
use std::fs;
use std::path::Path;
use std::process::Command;
use tempfile::tempdir;

fn init_git(dir: &Path) {
    assert!(
        Command::new("git")
            .args(["init", "-q"])
            .current_dir(dir)
            .status()
            .unwrap()
            .success()
    );
}

#[test]
fn init_creates_a_minimal_project_with_a_listable_example_task() {
    let dir = tempdir().unwrap();
    init_git(dir.path());

    let out = run_agile(dir.path(), &["init"]);

    assert!(out.status.success(), "{out:?}");
    assert_eq!(
        fs::read_to_string(dir.path().join("mdagile.toml")).unwrap(),
        ""
    );
    let file_content = "\
- [ ] Write your first task
";
    assert_eq!(
        fs::read_to_string(dir.path().join("tasks.agile.md")).unwrap(),
        file_content
    );
    assert!(run_check(dir.path()).status.success());
    let list = run_task_list(dir.path());
    assert!(list.status.success(), "{list:?}");
    assert!(
        String::from_utf8(list.stdout)
            .unwrap()
            .contains("Write your first task")
    );
}

#[test]
fn init_suggests_optional_autogit_setup_after_success() {
    let dir = tempdir().unwrap();
    init_git(dir.path());

    let out = run_agile(dir.path(), &["init"]);

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(stdout.contains("Optional:"), "{stdout}");
    assert!(stdout.contains("autogit add ."), "{stdout}");
    assert!(stdout.contains("mdagile-autogit"), "{stdout}");
}

#[test]
fn init_outside_git_fails_with_git_init_guidance_and_creates_no_files() {
    let dir = tempdir().unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert_eq!(out.status.code(), Some(1), "{out:?}");
    assert!(String::from_utf8(out.stderr).unwrap().contains("git init"));
    assert_eq!(fs::read_dir(dir.path()).unwrap().count(), 0);
}

#[test]
fn init_outside_git_reports_git_setup_before_an_invalid_existing_config() {
    let dir = tempdir().unwrap();
    let file_content = "not valid TOML";
    fs::write(dir.path().join("mdagile.toml"), file_content).unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert_eq!(out.status.code(), Some(1), "{out:?}");
    let stderr = String::from_utf8(out.stderr).unwrap();
    assert!(stderr.contains("git init"), "{stderr}");
    assert_eq!(
        fs::read_to_string(dir.path().join("mdagile.toml")).unwrap(),
        file_content
    );
    assert!(!dir.path().join("tasks.agile.md").exists());
}

#[test]
fn init_in_a_subdirectory_fails_with_repository_root_guidance() {
    let dir = tempdir().unwrap();
    init_git(dir.path());
    let nested = dir.path().join("nested");
    fs::create_dir(&nested).unwrap();

    let out = run_agile(&nested, &["init"]);

    assert_eq!(out.status.code(), Some(1), "{out:?}");
    assert!(
        String::from_utf8(out.stderr)
            .unwrap()
            .contains("repository root")
    );
    assert_eq!(fs::read_dir(&nested).unwrap().count(), 0);
}

#[test]
fn init_preserves_an_existing_configuration() {
    let dir = tempdir().unwrap();
    init_git(dir.path());
    let file_content = "\
[Properties.feature]
brief = \"A new feature\"
";
    fs::write(dir.path().join("mdagile.toml"), file_content).unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert!(out.status.success(), "{out:?}");
    assert_eq!(
        fs::read_to_string(dir.path().join("mdagile.toml")).unwrap(),
        file_content
    );
}

#[test]
fn init_preserves_a_hidden_configuration_without_creating_a_conflict() {
    let dir = tempdir().unwrap();
    init_git(dir.path());
    let file_content = "\
[Properties.feature]
brief = \"A new feature\"
";
    fs::write(dir.path().join(".mdagile.toml"), file_content).unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert!(out.status.success(), "{out:?}");
    assert_eq!(
        fs::read_to_string(dir.path().join(".mdagile.toml")).unwrap(),
        file_content
    );
    assert!(!dir.path().join("mdagile.toml").exists());
}

#[test]
fn init_preserves_an_existing_task_file() {
    let dir = tempdir().unwrap();
    init_git(dir.path());
    let file_content = "\
- [ ] Keep my task
";
    fs::write(dir.path().join("tasks.agile.md"), file_content).unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert!(out.status.success(), "{out:?}");
    assert_eq!(
        fs::read_to_string(dir.path().join("tasks.agile.md")).unwrap(),
        file_content
    );
}

#[test]
fn init_rejects_a_bare_repository_without_creating_project_files() {
    let dir = tempdir().unwrap();
    assert!(
        Command::new("git")
            .args(["init", "--bare", "-q"])
            .current_dir(dir.path())
            .status()
            .unwrap()
            .success()
    );

    let out = run_agile(dir.path(), &["init"]);

    assert_eq!(out.status.code(), Some(1), "{out:?}");
    assert!(String::from_utf8(out.stderr).unwrap().contains("git init"));
    assert!(!dir.path().join("mdagile.toml").exists());
    assert!(!dir.path().join("tasks.agile.md").exists());
}

#[test]
fn init_reports_a_directory_blocking_the_task_file() {
    let dir = tempdir().unwrap();
    init_git(dir.path());
    fs::create_dir(dir.path().join("tasks.agile.md")).unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert_eq!(out.status.code(), Some(1), "{out:?}");
    let stderr = String::from_utf8(out.stderr).unwrap();
    assert!(stderr.contains("tasks.agile.md"), "{stderr}");
    assert!(stderr.contains("not a file"), "{stderr}");
    assert!(dir.path().join("tasks.agile.md").is_dir());
}
