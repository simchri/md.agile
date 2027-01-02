//! Minimal project setup for `agile init`.

use std::fs::OpenOptions;
use std::io::{ErrorKind, Write};
use std::path::Path;
use std::process::Command;

pub fn run(root: &Path) {
    if let Err(message) = initialize(root, &mut std::io::stdout().lock()) {
        log::error!("{message}");
        std::process::exit(1);
    }
}

fn initialize(root: &Path, out: &mut impl Write) -> Result<(), String> {
    let git = Command::new("git")
        .args(["rev-parse", "--is-inside-work-tree", "--show-cdup"])
        .current_dir(root)
        .output()
        .map_err(|e| format!("cannot run git: {e}"))?;
    if !git.status.success() {
        return Err(format!(
            "current directory is not a Git working tree; run `git init` first.\n{}",
            String::from_utf8_lossy(&git.stderr).trim()
        ));
    }
    let location = String::from_utf8(git.stdout)
        .map_err(|e| format!("cannot read Git working-tree location: {e}"))?;
    let mut lines = location.lines();
    if lines.next() != Some("true") {
        return Err("current directory is not a Git working tree; run `git init` first.".into());
    }
    if lines.any(|line| !line.is_empty()) {
        return Err("run `agile init` from the Git repository root, not a subdirectory.".into());
    }

    let hidden_config = root.join(".mdagile.toml");
    if hidden_config
        .try_exists()
        .map_err(|e| format!("cannot inspect .mdagile.toml: {e}"))?
    {
        if !hidden_config.is_file() {
            return Err(".mdagile.toml exists but is not a file".into());
        }
        writeln!(out, "Kept existing .mdagile.toml").map_err(|e| e.to_string())?;
    } else {
        create_file(root, "mdagile.toml", "", out)?;
    }
    let file_content = "\
- [ ] Write your first task
";
    create_file(root, "tasks.agile.md", file_content, out)?;
    writeln!(
        out,
        "Edit tasks.agile.md, then run `agile task list` and `agile check`."
    )
    .map_err(|e| e.to_string())?;
    writeln!(
        out,
        "Optional: run `autogit add .` for automatic Git sync (requires mdagile-autogit)."
    )
    .map_err(|e| e.to_string())
}

fn create_file(root: &Path, name: &str, content: &str, out: &mut impl Write) -> Result<(), String> {
    let path = root.join(name);
    match OpenOptions::new().write(true).create_new(true).open(&path) {
        Ok(mut file) => {
            file.write_all(content.as_bytes())
                .map_err(|e| format!("cannot write {name}: {e}"))?;
            writeln!(out, "Created {name}").map_err(|e| e.to_string())
        }
        Err(e) if e.kind() == ErrorKind::AlreadyExists => {
            if !path.is_file() {
                return Err(format!("{name} exists but is not a file"));
            }
            writeln!(out, "Kept existing {name}").map_err(|e| e.to_string())
        }
        Err(e) => Err(format!("cannot create {name}: {e}")),
    }
}
