use crate::helpers::{run_agile, run_check, run_task_list};
use std::fs;
use std::io::Write;
use std::path::Path;
use std::process::{Command, Output, Stdio};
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

fn interactive_init(dir: &Path, state: &Path, autogit_installed: bool) -> Command {
    let mut command = Command::new("script");
    command
        .args(["-qec", "exec \"$AGILE_TEST_BIN\" init", "/dev/null"])
        .current_dir(dir)
        .env("AGILE_TEST_BIN", env!("CARGO_BIN_EXE_agile"))
        .env("AUTOGIT_GLOBAL_CONFIG", state.join("autogit.toml"))
        .env("AUTOGIT_LOG_DIR", state.join("logs"))
        .env("GIT_CONFIG_GLOBAL", "/dev/null")
        .env("GIT_CONFIG_NOSYSTEM", "1");
    let path = if autogit_installed {
        std::env::join_paths([
            Path::new(env!("CARGO_MANIFEST_DIR")).join("../../autogit/bin"),
            Path::new("/usr/bin").to_path_buf(),
            Path::new("/bin").to_path_buf(),
        ])
        .unwrap()
    } else {
        "/usr/bin:/bin".into()
    };
    command.env("PATH", path);
    command
}

fn run_with_answers(mut command: Command, answers: &str) -> Output {
    let mut child = command
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    child
        .stdin
        .take()
        .unwrap()
        .write_all(answers.as_bytes())
        .unwrap();
    child.wait_with_output().unwrap()
}

fn set_git_identity(dir: &Path) {
    assert!(
        Command::new("git")
            .args(["config", "user.name", "Init Test"])
            .current_dir(dir)
            .status()
            .unwrap()
            .success()
    );
    assert!(
        Command::new("git")
            .args(["config", "user.email", "init@example.test"])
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
fn init_does_not_offer_autogit_setup_without_an_interactive_terminal() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());
    let path = std::env::join_paths([
        Path::new(env!("CARGO_MANIFEST_DIR")).join("../../autogit/bin"),
        Path::new("/usr/bin").to_path_buf(),
        Path::new("/bin").to_path_buf(),
    ])
    .unwrap();

    let out = Command::new(env!("CARGO_BIN_EXE_agile"))
        .arg("init")
        .current_dir(dir.path())
        .env("PATH", path)
        .env("AUTOGIT_GLOBAL_CONFIG", state.path().join("autogit.toml"))
        .env("AUTOGIT_LOG_DIR", state.path().join("logs"))
        .output()
        .unwrap();

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(!stdout.contains("autogit"), "{stdout}");
    assert!(!state.path().join("autogit.toml").exists());
    assert!(!dir.path().join(".autogit.toml").exists());
}

#[test]
fn init_guides_users_through_committing_setup_files_and_registering_autogit() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());
    set_git_identity(dir.path());

    let out = run_with_answers(interactive_init(dir.path(), state.path(), true), "y\ny\n");

    assert!(out.status.success(), "{out:?}");
    let registration = fs::read_to_string(state.path().join("autogit.toml")).unwrap();
    assert!(registration.contains(dir.path().to_str().unwrap()));
    let tree = Command::new("git")
        .args(["ls-tree", "--name-only", "HEAD"])
        .current_dir(dir.path())
        .output()
        .unwrap();
    assert!(tree.status.success(), "{tree:?}");
    let files = String::from_utf8(tree.stdout).unwrap();
    assert!(files.lines().any(|file| file == "mdagile.toml"), "{files}");
    assert!(
        files.lines().any(|file| file == "tasks.agile.md"),
        "{files}"
    );
    let configuration = Command::new("git")
        .args(["show", "HEAD:.autogit.toml"])
        .current_dir(dir.path())
        .output()
        .unwrap();
    assert!(configuration.status.success(), "{configuration:?}");
    assert_eq!(
        String::from_utf8(configuration.stdout).unwrap(),
        fs::read_to_string(dir.path().join(".autogit.toml")).unwrap()
    );
}

#[test]
fn init_defaults_to_not_registering_autogit() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());

    let out = run_with_answers(interactive_init(dir.path(), state.path(), true), "\n");

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(stdout.contains("Set up autogit"), "{stdout}");
    assert!(!state.path().join("autogit.toml").exists());
    assert!(!dir.path().join(".autogit.toml").exists());
}

#[test]
fn init_skips_autogit_registration_when_the_setup_commit_is_declined() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());

    let out = run_with_answers(interactive_init(dir.path(), state.path(), true), "y\nn\n");

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(stdout.contains("Commit setup files"), "{stdout}");
    assert!(stdout.contains("Autogit setup skipped"), "{stdout}");
    assert!(!state.path().join("autogit.toml").exists());
    assert!(!dir.path().join(".autogit.toml").exists());
}

#[test]
fn init_leaves_unrelated_staged_files_out_of_the_setup_commit() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());
    set_git_identity(dir.path());
    let file_content = "Keep this staged change";
    fs::write(dir.path().join("unrelated.txt"), file_content).unwrap();
    assert!(
        Command::new("git")
            .args(["add", "--", "unrelated.txt"])
            .current_dir(dir.path())
            .status()
            .unwrap()
            .success()
    );

    let out = run_with_answers(interactive_init(dir.path(), state.path(), true), "y\ny\n");

    assert!(out.status.success(), "{out:?}");
    let staged = Command::new("git")
        .args(["diff", "--cached", "--name-only"])
        .current_dir(dir.path())
        .output()
        .unwrap();
    assert!(staged.status.success(), "{staged:?}");
    assert_eq!(
        String::from_utf8(staged.stdout).unwrap().trim(),
        "unrelated.txt"
    );
    let tree = Command::new("git")
        .args(["ls-tree", "--name-only", "HEAD"])
        .current_dir(dir.path())
        .output()
        .unwrap();
    assert!(tree.status.success(), "{tree:?}");
    assert!(
        !String::from_utf8(tree.stdout)
            .unwrap()
            .contains("unrelated.txt")
    );
}

#[test]
fn init_commits_autogit_configuration_without_another_setup_commit_prompt() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());
    set_git_identity(dir.path());
    let mut file_content = "";
    fs::write(dir.path().join("mdagile.toml"), file_content).unwrap();
    file_content = "\
- [ ] Keep my task
";
    fs::write(dir.path().join("tasks.agile.md"), file_content).unwrap();
    assert!(
        Command::new("git")
            .args(["add", "--", "mdagile.toml", "tasks.agile.md"])
            .current_dir(dir.path())
            .status()
            .unwrap()
            .success()
    );
    assert!(
        Command::new("git")
            .args(["commit", "-q", "-m", "Existing setup"])
            .current_dir(dir.path())
            .status()
            .unwrap()
            .success()
    );

    let out = run_with_answers(interactive_init(dir.path(), state.path(), true), "y\n");

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(!stdout.contains("Commit setup files"), "{stdout}");
    assert!(state.path().join("autogit.toml").is_file());
    let count = Command::new("git")
        .args(["rev-list", "--count", "HEAD"])
        .current_dir(dir.path())
        .output()
        .unwrap();
    assert!(count.status.success(), "{count:?}");
    assert_eq!(String::from_utf8(count.stdout).unwrap().trim(), "2");
}

#[test]
fn init_leaves_already_committed_autogit_configuration_unchanged() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());
    set_git_identity(dir.path());
    let mut file_content = "";
    fs::write(dir.path().join("mdagile.toml"), file_content).unwrap();
    file_content = "\
- [ ] Keep my task
";
    fs::write(dir.path().join("tasks.agile.md"), file_content).unwrap();
    file_content = "stage_untracked = true";
    fs::write(dir.path().join(".autogit.toml"), file_content).unwrap();
    assert!(
        Command::new("git")
            .args([
                "add",
                "--",
                "mdagile.toml",
                "tasks.agile.md",
                ".autogit.toml"
            ])
            .current_dir(dir.path())
            .status()
            .unwrap()
            .success()
    );
    assert!(
        Command::new("git")
            .args(["commit", "-q", "-m", "Existing setup"])
            .current_dir(dir.path())
            .status()
            .unwrap()
            .success()
    );

    let out = run_with_answers(interactive_init(dir.path(), state.path(), true), "y\n");

    assert!(out.status.success(), "{out:?}");
    assert_eq!(
        fs::read_to_string(dir.path().join(".autogit.toml")).unwrap(),
        file_content
    );
    let count = Command::new("git")
        .args(["rev-list", "--count", "HEAD"])
        .current_dir(dir.path())
        .output()
        .unwrap();
    assert!(count.status.success(), "{count:?}");
    assert_eq!(String::from_utf8(count.stdout).unwrap().trim(), "1");
}

#[test]
fn init_reports_failure_when_git_refuses_to_add_autogit_configuration() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());
    set_git_identity(dir.path());
    let file_content = "\
.autogit.toml
";
    fs::write(dir.path().join(".gitignore"), file_content).unwrap();

    let out = run_with_answers(interactive_init(dir.path(), state.path(), true), "y\ny\n");

    assert!(!out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(
        stdout.contains("cannot commit autogit configuration"),
        "{stdout}"
    );
    assert!(stdout.contains(".autogit.toml"), "{stdout}");
}

#[test]
fn init_does_not_offer_autogit_when_it_is_not_installed() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());

    let out = run_with_answers(interactive_init(dir.path(), state.path(), false), "");

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(!stdout.contains("autogit"), "{stdout}");
    assert!(!state.path().join("autogit.toml").exists());
}

#[test]
fn init_does_not_register_autogit_when_the_setup_commit_fails() {
    let dir = tempdir().unwrap();
    let state = tempdir().unwrap();
    init_git(dir.path());
    let mut command = interactive_init(dir.path(), state.path(), true);
    command
        .env("GIT_AUTHOR_NAME", "")
        .env("GIT_AUTHOR_EMAIL", "");

    let out = run_with_answers(command, "y\ny\n");

    assert!(!out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(stdout.contains("cannot commit setup files"), "{stdout}");
    assert!(!state.path().join("autogit.toml").exists());
    assert!(!dir.path().join(".autogit.toml").exists());
}

#[test]
fn init_reports_ready_with_nothing_to_do_for_an_existing_setup() {
    let dir = tempdir().unwrap();
    init_git(dir.path());
    let mut file_content = "";
    fs::write(dir.path().join("mdagile.toml"), file_content).unwrap();
    file_content = "\
- [ ] Keep my task
";
    fs::write(dir.path().join("tasks.agile.md"), file_content).unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(
        stdout.contains("Everything is ready. Nothing to do."),
        "{stdout}"
    );
    assert!(!stdout.contains("Created"), "{stdout}");
    assert_eq!(
        fs::read_to_string(dir.path().join("tasks.agile.md")).unwrap(),
        file_content
    );
}

#[test]
fn init_reports_ready_with_nothing_to_do_for_an_existing_hidden_setup() {
    let dir = tempdir().unwrap();
    init_git(dir.path());
    let mut file_content = "";
    fs::write(dir.path().join(".mdagile.toml"), file_content).unwrap();
    file_content = "\
- [ ] Keep my task
";
    fs::write(dir.path().join("tasks.agile.md"), file_content).unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(
        stdout.contains("Everything is ready. Nothing to do."),
        "{stdout}"
    );
    assert!(!dir.path().join("mdagile.toml").exists());
}

#[test]
fn init_does_not_report_nothing_to_do_when_it_creates_a_task_file() {
    let dir = tempdir().unwrap();
    init_git(dir.path());
    let file_content = "";
    fs::write(dir.path().join("mdagile.toml"), file_content).unwrap();

    let out = run_agile(dir.path(), &["init"]);

    assert!(out.status.success(), "{out:?}");
    let stdout = String::from_utf8(out.stdout).unwrap();
    assert!(stdout.contains("Created tasks.agile.md"), "{stdout}");
    assert!(!stdout.contains("Nothing to do"), "{stdout}");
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
