//! Minimal project setup for `agile init`.

use std::fs::OpenOptions;
use std::io::{BufRead, ErrorKind, IsTerminal, Write};
use std::path::Path;
use std::process::Command;

pub fn run(root: &Path) {
    let stdin = std::io::stdin();
    let stdout = std::io::stdout();
    let interactive = stdin.is_terminal() && stdout.is_terminal();
    let mut input = stdin.lock();
    let mut out = stdout.lock();
    let result = initialize(root, &mut out).and_then(|files| {
        if interactive {
            offer_autogit(root, &files, &mut input, &mut out)
        } else {
            Ok(())
        }
    });
    if let Err(message) = result {
        log::error!("{message}");
        std::process::exit(1);
    }
}

fn initialize(root: &Path, out: &mut impl Write) -> Result<[&'static str; 2], String> {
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
    let (config_created, config_name) = if hidden_config
        .try_exists()
        .map_err(|e| format!("cannot inspect .mdagile.toml: {e}"))?
    {
        if !hidden_config.is_file() {
            return Err(".mdagile.toml exists but is not a file".into());
        }
        writeln!(out, "Kept existing .mdagile.toml").map_err(|e| e.to_string())?;
        (false, ".mdagile.toml")
    } else {
        (create_file(root, "mdagile.toml", "", out)?, "mdagile.toml")
    };
    let file_content = "\
- [ ] Write your first task
";
    let tasks_created = create_file(root, "tasks.agile.md", file_content, out)?;
    if !config_created && !tasks_created {
        writeln!(out, "Everything is ready. Nothing to do.").map_err(|e| e.to_string())?;
    }
    writeln!(
        out,
        "Edit tasks.agile.md, then run `agile task list` and `agile check`."
    )
    .map_err(|e| e.to_string())?;
    Ok([config_name, "tasks.agile.md"])
}

fn offer_autogit(
    root: &Path,
    files: &[&str],
    input: &mut impl BufRead,
    out: &mut impl Write,
) -> Result<(), String> {
    let probe = match Command::new("autogit")
        .arg("--help")
        .current_dir(root)
        .output()
    {
        Ok(output) => output,
        Err(e) if e.kind() == ErrorKind::NotFound => return Ok(()),
        Err(e) => return Err(format!("cannot run autogit: {e}")),
    };
    if !probe.status.success() {
        return Err(format!(
            "cannot inspect autogit: {}",
            String::from_utf8_lossy(&probe.stderr).trim()
        ));
    }
    writeln!(
        out,
        "Autogit can automatically commit tracked changes and pull/push this repository.\nSetting it up also commits its new .autogit.toml configuration."
    )
    .map_err(|e| e.to_string())?;
    if !confirm(input, out, "Set up autogit for this repository? [y/N] ")? {
        writeln!(out, "Autogit setup skipped.").map_err(|e| e.to_string())?;
        return Ok(());
    }

    let head = Command::new("git")
        .args(["rev-parse", "--verify", "--quiet", "HEAD"])
        .current_dir(root)
        .output()
        .map_err(|e| format!("cannot inspect Git history: {e}"))?;
    if !head.status.success() && head.status.code() != Some(1) {
        return Err(format!(
            "cannot inspect Git history: {}",
            String::from_utf8_lossy(&head.stderr).trim()
        ));
    }
    let mut untracked = Vec::new();
    for &file in files {
        if !head.status.success()
            || git_output(root, &["ls-files", "--cached", "--", file])?.is_empty()
        {
            untracked.push(file);
        }
    }
    if !untracked.is_empty() {
        writeln!(
            out,
            "Autogit ignores untracked files and needs an existing commit."
        )
        .map_err(|e| e.to_string())?;
        let paths = untracked.join(" ");
        if !confirm(
            input,
            out,
            &format!("Commit setup files now (only {paths})? [y/N] "),
        )? {
            writeln!(
                out,
                "Autogit setup skipped. When ready, run:\n  git add -- {paths}\n  git commit --only -m \"Initialize md.agile\" -- {paths}\n  autogit add ."
            )
            .map_err(|e| e.to_string())?;
            return Ok(());
        }
        commit_files(root, &untracked, "Initialize md.agile")
            .map_err(|e| format!("cannot commit setup files: {e}"))?;
        writeln!(out, "Committed setup files.").map_err(|e| e.to_string())?;
    }

    let registration = Command::new("autogit")
        .args(["add", "."])
        .current_dir(root)
        .output()
        .map_err(|e| format!("cannot register this repository with autogit: {e}"))?;
    if !registration.status.success() {
        return Err(format!(
            "cannot register this repository with autogit: {}",
            String::from_utf8_lossy(&registration.stderr).trim()
        ));
    }
    out.write_all(&registration.stdout)
        .map_err(|e| e.to_string())?;
    out.write_all(&registration.stderr)
        .map_err(|e| e.to_string())?;
    if git_output(
        root,
        &["ls-tree", "--name-only", "HEAD", "--", ".autogit.toml"],
    )?
    .is_empty()
    {
        commit_files(root, &[".autogit.toml"], "Configure autogit")
            .map_err(|e| format!("cannot commit autogit configuration: {e}"))?;
        writeln!(out, "Committed .autogit.toml.").map_err(|e| e.to_string())?;
    }
    if git_output(root, &["remote"])?.is_empty() {
        writeln!(
            out,
            "No Git remote is configured. Add a remote before expecting pull/push to work."
        )
        .map_err(|e| e.to_string())?;
    }
    writeln!(
        out,
        "Run `autogit status` to check the background service and sync status.\nCommit other new files yourself so autogit can track them."
    )
    .map_err(|e| e.to_string())
}

fn confirm(input: &mut impl BufRead, out: &mut impl Write, prompt: &str) -> Result<bool, String> {
    loop {
        write!(out, "{prompt}").map_err(|e| e.to_string())?;
        out.flush().map_err(|e| e.to_string())?;
        let mut answer = String::new();
        if input.read_line(&mut answer).map_err(|e| e.to_string())? == 0 {
            return Err("input closed during optional autogit setup; run `agile init` in a terminal to try again.".into());
        }
        match answer.trim().to_ascii_lowercase().as_str() {
            "y" | "yes" => return Ok(true),
            "" | "n" | "no" => return Ok(false),
            _ => writeln!(out, "Please answer yes or no.").map_err(|e| e.to_string())?,
        }
    }
}

fn git_output(root: &Path, args: &[&str]) -> Result<Vec<u8>, String> {
    let output = Command::new("git")
        .args(args)
        .current_dir(root)
        .output()
        .map_err(|e| format!("cannot run git: {e}"))?;
    if !output.status.success() {
        return Err(format!(
            "git {} failed: {}",
            args.join(" "),
            String::from_utf8_lossy(&output.stderr).trim()
        ));
    }
    Ok(output.stdout)
}

fn commit_files(root: &Path, files: &[&str], message: &str) -> Result<(), String> {
    let mut add_args = vec!["add", "--"];
    add_args.extend_from_slice(files);
    git_output(root, &add_args)?;
    let mut commit_args = vec!["commit", "--only", "-m", message, "--"];
    commit_args.extend_from_slice(files);
    git_output(root, &commit_args)?;
    Ok(())
}

fn create_file(
    root: &Path,
    name: &str,
    content: &str,
    out: &mut impl Write,
) -> Result<bool, String> {
    let path = root.join(name);
    match OpenOptions::new().write(true).create_new(true).open(&path) {
        Ok(mut file) => {
            file.write_all(content.as_bytes())
                .map_err(|e| format!("cannot write {name}: {e}"))?;
            writeln!(out, "Created {name}").map_err(|e| e.to_string())?;
            Ok(true)
        }
        Err(e) if e.kind() == ErrorKind::AlreadyExists => {
            if !path.is_file() {
                return Err(format!("{name} exists but is not a file"));
            }
            writeln!(out, "Kept existing {name}").map_err(|e| e.to_string())?;
            Ok(false)
        }
        Err(e) => Err(format!("cannot create {name}: {e}")),
    }
}
