//! Runs a form validation script (see README.vision.md "Forms & Fields" and
//! `doc/usage/form_validation_scripts.md` for the JSON interface).
//!
//! Hardening: the script is executed directly (no shell, no arguments) and
//! only if its current content is approved in the [`TrustStore`]. Its JSON
//! input goes over stdin, the environment is cleared, the working directory
//! is the project root, and a timeout plus an output-size cap bound what a
//! hung or runaway script can do. This does NOT block the script's own file
//! or network access -- it is not an OS-level sandbox.

use crate::trust::{FingerprintError, ScriptPathError, TrustStore, fingerprint};
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::io::{Read, Write};
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::mpsc;
use std::time::{Duration, Instant};

/// JSON sent to the script on stdin: only the form's own fields, never other
/// properties/fields of the task.
#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct ScriptInput {
    pub form: String,
    pub task: TaskInfo,
    /// Field `[Field.X]` key -> value.
    pub fields: BTreeMap<String, String>,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct TaskInfo {
    pub title: String,
    /// 1-based source line of the task.
    pub line: usize,
}

/// JSON the script prints to stdout. A script that ran properly always exits
/// 0, whether or not the form is valid.
#[derive(Debug, Clone, PartialEq, Deserialize)]
pub struct ScriptOutput {
    pub valid: bool,
    #[serde(default)]
    pub errors: Vec<ScriptError>,
}

#[derive(Debug, Clone, PartialEq, Deserialize)]
pub struct ScriptError {
    /// Key of the offending field, if the error is about one field.
    #[serde(default)]
    pub field: Option<String>,
    pub message: String,
}

#[derive(Debug, Clone)]
pub struct Limits {
    pub timeout: Duration,
    pub max_output_bytes: usize,
    /// Total time for all scripts of one check pass; tasks not reached in
    /// time are skipped. `None` means no overall limit.
    pub total_budget: Option<Duration>,
}

impl Default for Limits {
    fn default() -> Self {
        Limits {
            timeout: Duration::from_secs(10),
            max_output_bytes: 1024 * 1024,
            total_budget: None,
        }
    }
}

/// The script could not be run properly -- distinct from it reporting the
/// form as invalid.
#[derive(Debug)]
pub enum RunError {
    Path(ScriptPathError),
    Untrusted,
    /// The user's trust store could not be read, so no script can be approved.
    TrustStoreUnavailable(String),
    Io(std::io::Error),
    /// The approved script could not be created or executed in the temporary directory.
    TempDir {
        dir: PathBuf,
        source: std::io::Error,
    },
    NonZeroExit {
        code: Option<i32>,
        stderr: String,
    },
    Timeout,
    OutputTooLarge,
    InvalidOutput(String),
}

impl std::fmt::Display for RunError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            RunError::Path(e) => write!(f, "invalid script path: {e}"),
            RunError::Untrusted => f.write_str("script is not trusted"),
            RunError::TrustStoreUnavailable(reason) => {
                write!(
                    f,
                    "no script can be trusted because the trust store is unavailable: {reason}"
                )
            }
            RunError::Io(e) => write!(f, "could not run script: {e}"),
            RunError::TempDir { dir, source } => write!(
                f,
                "could not create or execute the script in the temporary directory {}: {source}. \
                 The directory must be writable and not mounted noexec; set TMPDIR to another location",
                dir.display()
            ),
            RunError::NonZeroExit { code, stderr } => {
                match code {
                    Some(code) => write!(f, "script exited with status {code}")?,
                    None => f.write_str("script was terminated by a signal")?,
                }
                if !stderr.trim().is_empty() {
                    write!(f, ": {}", stderr.trim())?;
                }
                Ok(())
            }
            RunError::Timeout => f.write_str("script timed out"),
            RunError::OutputTooLarge => f.write_str("script output exceeded the size limit"),
            RunError::InvalidOutput(e) => write!(f, "script printed invalid JSON output: {e}"),
        }
    }
}

type Captured = std::io::Result<Vec<u8>>;

/// Reads at most `max + 1` bytes, so an oversized stream is detectable
/// without buffering it entirely.
fn capture(mut stream: impl Read + Send + 'static, max: usize) -> mpsc::Receiver<Captured> {
    let (tx, rx) = mpsc::channel();
    std::thread::spawn(move || {
        let mut buf = Vec::new();
        let result = (&mut stream)
            .take(max as u64 + 1)
            .read_to_end(&mut buf)
            .map(|_| buf);
        let _ = tx.send(result);
    });
    rx
}

static COPY_COUNTER: AtomicU64 = AtomicU64::new(0);

/// A private, executable copy of the approved script bytes, removed on drop.
struct ExecutableCopy(PathBuf);

impl ExecutableCopy {
    fn create(dir: &Path, content: &[u8]) -> std::io::Result<Self> {
        use std::os::unix::fs::OpenOptionsExt;
        // `create_new` refuses to follow a pre-planted file or symlink. A name
        // can already exist as a leftover of a killed process whose pid was
        // reused, so take the next one.
        let (path, mut file) = loop {
            let name = format!(
                "mdagile-script-{}-{}",
                std::process::id(),
                COPY_COUNTER.fetch_add(1, Ordering::Relaxed)
            );
            let path = dir.join(name);
            match std::fs::OpenOptions::new()
                .write(true)
                .create_new(true)
                .mode(0o700)
                .open(&path)
            {
                Err(e) if e.kind() == std::io::ErrorKind::AlreadyExists => continue,
                other => break (path, other?),
            }
        };
        let copy = ExecutableCopy(path);
        file.write_all(content)?;
        Ok(copy)
    }

    fn path(&self) -> &Path {
        &self.0
    }
}

impl Drop for ExecutableCopy {
    fn drop(&mut self) {
        let _ = std::fs::remove_file(&self.0);
    }
}

/// Spawning a freshly written file can fail with ETXTBSY if another thread
/// forked while our write handle was still open; that clears within moments.
fn spawn_retrying_busy(executable: &Path, root: &Path) -> Result<Child, RunError> {
    const ETXTBSY: i32 = 26;
    let mut attempts = 0;
    loop {
        let spawned = Command::new(executable)
            .env_clear()
            .env("PATH", "/usr/local/bin:/usr/bin:/bin")
            .current_dir(root)
            .process_group(0)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn();
        match spawned {
            Err(e) if e.raw_os_error() == Some(ETXTBSY) && attempts < 20 => {
                attempts += 1;
                std::thread::sleep(Duration::from_millis(10));
            }
            Err(e) if e.kind() == std::io::ErrorKind::PermissionDenied => {
                return Err(RunError::TempDir {
                    dir: executable.parent().unwrap_or(executable).to_path_buf(),
                    source: e,
                });
            }
            other => return other.map_err(RunError::Io),
        }
    }
}

/// A script that passed the path and trust checks, frozen as a private
/// executable copy of the approved bytes. Prepare it once and [`run`] it for
/// every task of one check pass; the copy is removed on drop.
///
/// [`run`]: PreparedScript::run
pub struct PreparedScript(ExecutableCopy);

impl PreparedScript {
    pub fn prepare(root: &Path, script: &str, store: &TrustStore) -> Result<Self, RunError> {
        Self::prepare_in(&std::env::temp_dir(), root, script, store)
    }

    fn prepare_in(
        temp_dir: &Path,
        root: &Path,
        script: &str,
        store: &TrustStore,
    ) -> Result<Self, RunError> {
        // The script is spawned with the project root as working directory, so
        // a relative temp path must be made absolute first.
        let temp_dir = temp_dir
            .canonicalize()
            .map_err(|source| RunError::TempDir {
                dir: temp_dir.to_path_buf(),
                source,
            })?;
        Self::prepare_with_hook(&temp_dir, root, script, store, || {})
    }

    /// `after_trust_check` runs between verifying the script's hash and
    /// freezing it -- the window in which the file could be tampered with.
    /// Tests use it to simulate that.
    fn prepare_with_hook(
        temp_dir: &Path,
        root: &Path,
        script: &str,
        store: &TrustStore,
        after_trust_check: impl FnOnce(),
    ) -> Result<Self, RunError> {
        let fp = fingerprint(root, script).map_err(|e| match e {
            FingerprintError::Path(e) => RunError::Path(e),
            FingerprintError::Read(e) => RunError::Io(e),
        })?;
        if let Some(reason) = store.unavailable_reason() {
            return Err(RunError::TrustStoreUnavailable(reason.to_string()));
        }
        if !store.is_trusted(script, &fp.sha256) {
            return Err(RunError::Untrusted);
        }
        after_trust_check();

        // Execute the bytes that were hashed, not whatever the path holds now.
        ExecutableCopy::create(temp_dir, &fp.content)
            .map(PreparedScript)
            .map_err(|source| RunError::TempDir {
                dir: temp_dir.to_path_buf(),
                source,
            })
    }

    pub fn run(
        &self,
        root: &Path,
        input: &ScriptInput,
        limits: &Limits,
    ) -> Result<ScriptOutput, RunError> {
        run_executable(self.0.path(), root, input, limits)
    }
}

/// One-off convenience: prepare and run in a single step.
/// Kills the script and everything it started: it runs in its own process
/// group, whose id is the child's pid.
fn kill_process_group(child: &mut Child) {
    // SAFETY: plain syscall with integer arguments.
    unsafe {
        libc::kill(-(child.id() as i32), libc::SIGKILL);
    }
    let _ = child.kill();
    let _ = child.wait();
}

pub fn run_script(
    root: &Path,
    script: &str,
    input: &ScriptInput,
    store: &TrustStore,
    limits: &Limits,
) -> Result<ScriptOutput, RunError> {
    PreparedScript::prepare(root, script, store)?.run(root, input, limits)
}

fn run_executable(
    executable: &Path,
    root: &Path,
    input: &ScriptInput,
    limits: &Limits,
) -> Result<ScriptOutput, RunError> {
    let mut child = spawn_retrying_busy(executable, root)?;

    let payload = serde_json::to_vec(input).expect("script input is always serializable");
    let mut stdin = child.stdin.take().expect("stdin was piped");
    // A script that never reads stdin must not block us: write off-thread and
    // ignore a broken pipe.
    std::thread::spawn(move || {
        let _ = stdin.write_all(&payload);
    });
    let stdout_rx = capture(
        child.stdout.take().expect("stdout was piped"),
        limits.max_output_bytes,
    );
    let stderr_rx = capture(child.stderr.take().expect("stderr was piped"), 64 * 1024);

    let deadline = Instant::now() + limits.timeout;
    let mut stdout: Option<Vec<u8>> = None;
    let status = loop {
        if let Ok(result) = stdout_rx.try_recv() {
            let bytes = result.map_err(RunError::Io)?;
            if bytes.len() > limits.max_output_bytes {
                kill_process_group(&mut child);
                return Err(RunError::OutputTooLarge);
            }
            stdout = Some(bytes);
        }
        if let Some(status) = child.try_wait().map_err(RunError::Io)? {
            break status;
        }
        if Instant::now() >= deadline {
            kill_process_group(&mut child);
            return Err(RunError::Timeout);
        }
        std::thread::sleep(Duration::from_millis(5));
    };

    // The script is done; anything it left running must not outlive it (and
    // may hold stdout open).
    kill_process_group(&mut child);

    let remaining = deadline.saturating_duration_since(Instant::now());
    let stdout = match stdout {
        Some(bytes) => bytes,
        None => stdout_rx
            .recv_timeout(remaining)
            .map_err(|_| RunError::Timeout)?
            .map_err(RunError::Io)?,
    };
    let stderr = stderr_rx
        .recv_timeout(Duration::from_millis(500))
        .ok()
        .and_then(Result::ok)
        .map(|bytes| String::from_utf8_lossy(&bytes).into_owned())
        .unwrap_or_default();

    if !status.success() {
        return Err(RunError::NonZeroExit {
            code: status.code(),
            stderr,
        });
    }
    if stdout.len() > limits.max_output_bytes {
        return Err(RunError::OutputTooLarge);
    }
    serde_json::from_slice(&stdout).map_err(|e| RunError::InvalidOutput(e.to_string()))
}

#[cfg(test)]
mod tests;
