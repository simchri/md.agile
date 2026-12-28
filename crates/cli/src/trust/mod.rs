//! Per-user trust store for form validation scripts (see README.vision.md
//! "Forms & Fields"). Running a script is a trust decision: an entry here
//! approves one script, identified by its project-relative path plus the
//! sha256 of its content, so editing the script revokes trust. The store
//! lives outside the repository so a cloned repo can't pre-trust itself, and
//! the key deliberately excludes the absolute project path, which differs
//! per CI runner.

use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::BTreeSet;
use std::ffi::OsString;
use std::path::{Component, Path, PathBuf};

#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
struct TrustEntry {
    script: String,
    sha256: String,
}

#[derive(Debug, Default, Serialize, Deserialize)]
pub struct TrustStore {
    trusted: BTreeSet<TrustEntry>,
    /// Set when the user's store could not be read: nothing is trusted, and
    /// the reason is reported instead of a misleading "script not trusted".
    #[serde(skip)]
    unavailable: Option<String>,
}

#[derive(Debug)]
pub enum TrustError {
    Io(std::io::Error),
    Malformed(serde_json::Error),
}

impl std::fmt::Display for TrustError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            TrustError::Io(e) => write!(f, "could not access trust store: {e}"),
            TrustError::Malformed(e) => write!(f, "trust store is malformed: {e}"),
        }
    }
}

impl TrustStore {
    /// An empty store standing in for one that could not be loaded.
    pub fn unavailable(reason: impl Into<String>) -> Self {
        TrustStore {
            unavailable: Some(reason.into()),
            ..Self::default()
        }
    }

    pub fn unavailable_reason(&self) -> Option<&str> {
        self.unavailable.as_deref()
    }

    /// A missing file is an empty store; an unreadable or malformed one is an error.
    pub fn load(path: &Path) -> Result<Self, TrustError> {
        match std::fs::read_to_string(path) {
            Ok(text) => serde_json::from_str(&text).map_err(TrustError::Malformed),
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(Self::default()),
            Err(e) => Err(TrustError::Io(e)),
        }
    }

    pub fn save(&self, path: &Path) -> Result<(), TrustError> {
        if let Some(parent) = path.parent() {
            std::fs::create_dir_all(parent).map_err(TrustError::Io)?;
        }
        let json = serde_json::to_string_pretty(self).map_err(TrustError::Malformed)?;
        // Write a sibling temp file and rename it over the store, so readers
        // never see a half-written file.
        let mut temp_name = path.file_name().unwrap_or_default().to_os_string();
        temp_name.push(format!(".{}.tmp", std::process::id()));
        let temp_path = path.with_file_name(temp_name);
        let written = std::fs::write(&temp_path, json + "\n")
            .and_then(|()| std::fs::rename(&temp_path, path));
        if written.is_err() {
            let _ = std::fs::remove_file(&temp_path);
        }
        written.map_err(TrustError::Io)
    }

    pub fn is_trusted(&self, script: &str, sha256: &str) -> bool {
        self.trusted.contains(&TrustEntry {
            script: script.to_string(),
            sha256: sha256.to_string(),
        })
    }

    pub fn trust(&mut self, script: &str, sha256: &str) {
        self.trusted.insert(TrustEntry {
            script: script.to_string(),
            sha256: sha256.to_string(),
        });
    }
}

pub fn sha256_hex(bytes: &[u8]) -> String {
    Sha256::digest(bytes)
        .iter()
        .map(|b| format!("{b:02x}"))
        .collect()
}

/// `$XDG_CONFIG_HOME/mdagile/trust.json`, else `$HOME/.config/mdagile/trust.json`.
pub fn default_store_path(env: impl Fn(&str) -> Option<OsString>) -> Option<PathBuf> {
    let config_home = env("XDG_CONFIG_HOME")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .or_else(|| {
            env("HOME")
                .filter(|v| !v.is_empty())
                .map(|home| PathBuf::from(home).join(".config"))
        })?;
    Some(config_home.join("mdagile").join("trust.json"))
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ScriptPathError {
    Absolute,
    OutsideProject,
    NotFound,
}

impl std::fmt::Display for ScriptPathError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(match self {
            ScriptPathError::Absolute => "absolute paths are not allowed",
            ScriptPathError::OutsideProject => "the path must stay inside the project",
            ScriptPathError::NotFound => "no such file",
        })
    }
}

/// Resolves a project-relative script path to the file it names, refusing
/// absolute paths, `..` traversal and symlinks that escape the project.
pub fn resolve_script(root: &Path, script: &str) -> Result<PathBuf, ScriptPathError> {
    let relative = Path::new(script);
    if relative.is_absolute() {
        return Err(ScriptPathError::Absolute);
    }
    if relative
        .components()
        .any(|c| matches!(c, Component::ParentDir))
    {
        return Err(ScriptPathError::OutsideProject);
    }
    let resolved = root
        .join(relative)
        .canonicalize()
        .map_err(|_| ScriptPathError::NotFound)?;
    let root = root.canonicalize().map_err(|_| ScriptPathError::NotFound)?;
    if !resolved.starts_with(&root) {
        return Err(ScriptPathError::OutsideProject);
    }
    if !resolved.is_file() {
        return Err(ScriptPathError::NotFound);
    }
    Ok(resolved)
}

#[derive(Debug)]
pub enum FingerprintError {
    Path(ScriptPathError),
    Read(std::io::Error),
}

impl std::fmt::Display for FingerprintError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            FingerprintError::Path(e) => write!(f, "{e}"),
            FingerprintError::Read(e) => write!(f, "cannot read script: {e}"),
        }
    }
}

/// A resolved script together with the exact bytes that were hashed. Callers
/// that execute the script must run `content`, not re-read `path`, so that
/// what runs is what was approved.
#[derive(Debug)]
pub struct ScriptFingerprint {
    pub path: PathBuf,
    pub content: Vec<u8>,
    /// sha256 of `content` -- the identity the trust store approves.
    pub sha256: String,
}

/// Resolves `script` inside `root`, reads it once and hashes what was read.
pub fn fingerprint(root: &Path, script: &str) -> Result<ScriptFingerprint, FingerprintError> {
    let path = resolve_script(root, script).map_err(FingerprintError::Path)?;
    let content = std::fs::read(&path).map_err(FingerprintError::Read)?;
    let sha256 = sha256_hex(&content);
    Ok(ScriptFingerprint {
        path,
        content,
        sha256,
    })
}

/// The current user's trust store location, from the process environment.
pub fn user_store_path() -> Option<PathBuf> {
    default_store_path(|name| std::env::var_os(name))
}

/// The current user's trust store. If it cannot be located or read, nothing
/// is trusted and the store carries the reason (see
/// [`TrustStore::unavailable_reason`]).
pub fn load_user_store_or_empty() -> TrustStore {
    load_store_or_unavailable(user_store_path().as_deref())
}

fn load_store_or_unavailable(path: Option<&Path>) -> TrustStore {
    let Some(path) = path else {
        let reason =
            "cannot determine the trust store location: neither XDG_CONFIG_HOME nor HOME is set";
        log::warn!("{reason} — treating every form validation script as untrusted");
        return TrustStore::unavailable(reason);
    };
    TrustStore::load(path).unwrap_or_else(|e| {
        let reason = format!("{e} ({})", path.display());
        log::warn!("{reason} — treating every form validation script as untrusted");
        TrustStore::unavailable(reason)
    })
}

#[cfg(test)]
mod tests;
