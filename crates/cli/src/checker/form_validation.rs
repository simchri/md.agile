//! E030 / E031 — runs each form's configured `validation` script (see
//! `doc/usage/form_validation_scripts.md`) against every task or subtask that
//! carries the form, and turns the verdict into issues:
//!
//! - E030 when the script ran and reported the form invalid, anchored at the
//!   offending field line (or the task line when no field is named / present);
//! - E031 when the script could not be run properly (untrusted, missing,
//!   crashed, timed out, bad output), anchored at the task line.
//!
//! This is deliberately not part of [`crate::rules::check_all`]: it executes
//! external programs and needs the project root and trust store, so callers
//! opt in explicitly (`agile check` does; the LSP does not run it on edits).

use crate::config::{Config, FormConfig};
use crate::form_script::{
    Limits, PreparedScript, RunError, ScriptError, ScriptInput, ScriptOutput, TaskInfo,
};
use crate::parser::{FileItem, Location};
use crate::rules::{ErrorCode, Issue, IssueData, NodeRef, for_each_node};
use crate::trust::TrustStore;
use std::collections::{BTreeMap, HashMap};
use std::path::Path;
use std::time::Instant;

/// Whether any form of the config has a validation script.
pub fn uses_form_scripts(config: &Config) -> bool {
    config.forms.values().any(|f| f.validation.is_some())
}

/// Runs the form scripts for one check pass. Each distinct script is verified
/// and frozen once, so all its tasks in this pass run the same approved
/// bytes; the next pass starts from scratch and re-verifies.
pub fn check_form_scripts(
    items: &[FileItem],
    root: &Path,
    config: &Config,
    store: &TrustStore,
    limits: &Limits,
) -> Vec<Issue> {
    let mut issues = Vec::new();
    let deadline = limits.total_budget.map(|budget| Instant::now() + budget);
    let mut skipped = SkippedTasks::default();
    let mut unrunnable: Vec<UnrunnableScript> = Vec::new();
    let mut prepared: HashMap<&str, Result<PreparedScript, RunError>> = HashMap::new();
    for_each_node(items, |node| {
        for active in config.active_forms(node.markers()) {
            let form_name = active.name;
            let form = active.config;
            let Some(script) = &form.validation else {
                continue;
            };

            if deadline.is_some_and(|d| Instant::now() >= d) {
                skipped.record(node, form_name, script);
                continue;
            }

            let form_fields = form_fields(form, config);
            let input = build_script_input(node, form_name, &form_fields);
            let prepared = prepared
                .entry(script.as_str())
                .or_insert_with(|| PreparedScript::prepare(root, script, store));
            let script_copy = match prepared {
                Ok(script_copy) => script_copy,
                Err(_) => {
                    // The same for every task of this file: reported once below.
                    UnrunnableScript::record(&mut unrunnable, node, form_name, script);
                    continue;
                }
            };
            let run_result = script_copy.run(root, &input, limits);
            let result = run_result.as_ref().map(Clone::clone);
            issues.extend(verdict_issues(
                node,
                form_name,
                script,
                &form_fields,
                result,
            ));
        }
    });
    for group in unrunnable {
        let Some(Err(error)) = prepared.get(group.script) else {
            continue;
        };
        issues.push(script_failed(
            &group.location,
            &group.form,
            group.script,
            error,
            group.tasks,
        ));
    }
    issues.extend(skipped.into_issue());
    issues
}

/// A script that could not be prepared (untrusted, missing, unreadable, ...)
/// fails identically for every task of a file, so it is reported once per
/// script and file, anchored at the first affected task.
struct UnrunnableScript<'a> {
    script: &'a str,
    form: String,
    location: Location,
    last_counted: Location,
    tasks: usize,
}

impl<'a> UnrunnableScript<'a> {
    fn record(groups: &mut Vec<Self>, node: NodeRef, form: &str, script: &'a str) {
        let location = node.location();
        let group = groups
            .iter_mut()
            .find(|g| g.script == script && g.location.path == location.path);
        match group {
            Some(group) => {
                // Nodes are visited in order, so a task with several forms is counted once.
                if group.last_counted != *location {
                    group.tasks += 1;
                    group.last_counted = location.clone();
                }
            }
            None => groups.push(UnrunnableScript {
                script,
                form: form.to_string(),
                location: location.clone(),
                last_counted: location.clone(),
                tasks: 1,
            }),
        }
    }
}

/// Tasks whose scripts were not started because the pass ran out of time.
#[derive(Default)]
struct SkippedTasks {
    /// Anchor of the summary issue: first skipped task, its form and script.
    first: Option<(Location, String, String)>,
    last_counted: Option<Location>,
    tasks: usize,
}

impl SkippedTasks {
    fn record(&mut self, node: NodeRef, form: &str, script: &str) {
        let location = node.location().clone();
        if self.first.is_none() {
            self.first = Some((location.clone(), form.to_string(), script.to_string()));
        }
        // Nodes are visited in order, so a task with several forms is counted once.
        if self.last_counted.as_ref() != Some(&location) {
            self.tasks += 1;
            self.last_counted = Some(location);
        }
    }

    fn into_issue(self) -> Option<Issue> {
        let (location, form, script) = self.first?;
        Some(Issue {
            location,
            code: ErrorCode::FormScriptFailed,
            message: format!(
                "Validation scripts could not run: time budget exhausted, {} tasks not validated",
                self.tasks
            ),
            column: 1,
            help: Some("Save again to re-run the validation scripts.".to_string()),
            data: Some(IssueData::FormScriptFailed { form, script }),
        })
    }
}

/// (toml key, display label) of each field of the form.
fn form_fields<'a>(form: &'a FormConfig, config: &'a Config) -> Vec<(&'a str, &'a str)> {
    form.fields
        .iter()
        .filter_map(|key| {
            config
                .fields
                .get(key)
                .map(|f| (key.as_str(), f.label.as_str()))
        })
        .collect()
}

/// The data sent to the script: the form's own fields, keyed by toml key.
fn build_script_input(node: NodeRef, form_name: &str, form_fields: &[(&str, &str)]) -> ScriptInput {
    let fields: BTreeMap<String, String> = form_fields
        .iter()
        .filter_map(|(key, label)| {
            node.fields()
                .iter()
                .find(|line| line.label == *label)
                .map(|line| (key.to_string(), line.value.trim().to_string()))
        })
        .collect();
    ScriptInput {
        form: form_name.to_string(),
        task: TaskInfo {
            title: node.title().to_string(),
            line: node.location().line,
        },
        fields,
    }
}

/// Turns the outcome of one script run into issues: none when valid, E030
/// per reported error when invalid, E031 when the script could not run.
fn verdict_issues(
    node: NodeRef,
    form_name: &str,
    script: &str,
    form_fields: &[(&str, &str)],
    result: Result<ScriptOutput, &RunError>,
) -> Vec<Issue> {
    match result {
        Ok(output) if output.valid => vec![],
        Ok(output) => {
            let errors = if output.errors.is_empty() {
                vec![ScriptError {
                    field: None,
                    message: "the form is not valid".to_string(),
                }]
            } else {
                output.errors
            };
            errors
                .into_iter()
                .map(|error| validation_failed(node, form_name, form_fields, error))
                .collect()
        }
        Err(error) => vec![script_failed(node.location(), form_name, script, error, 1)],
    }
}

/// `form_fields` maps the form's toml keys to display labels; the script
/// names fields by key.
fn validation_failed(
    node: NodeRef,
    form: &str,
    form_fields: &[(&str, &str)],
    error: ScriptError,
) -> Issue {
    let label_of_field = error.field.as_ref().and_then(|key| {
        form_fields
            .iter()
            .find(|(k, _)| k == key)
            .map(|(_, label)| *label)
    });
    let line_of_field = label_of_field.and_then(|label| {
        node.fields()
            .iter()
            .find(|f| f.label == label)
            .map(|f| f.location.clone())
    });
    let location = line_of_field.unwrap_or_else(|| node.location().clone());
    let message = match &error.field {
        Some(key) => format!(
            "Field \"{}\" is invalid: {}",
            label_of_field.unwrap_or(key),
            error.message
        ),
        None => format!("Form \"{form}\" is invalid: {}", error.message),
    };
    Issue {
        location,
        code: ErrorCode::FormValidationFailed,
        message,
        column: 1,
        help: None,
        data: Some(IssueData::FormValidationFailed {
            form: form.to_string(),
            field_key: error.field,
            message: error.message,
        }),
    }
}

fn script_failed(
    location: &Location,
    form: &str,
    script: &str,
    error: &RunError,
    affected_tasks: usize,
) -> Issue {
    let help = match error {
        RunError::Untrusted => Some(format!(
            "Review `{script}`, then approve it with `agile trust`. \
             On a CI runner use `agile trust --yes` before `agile check`."
        )),
        RunError::TrustStoreUnavailable(_) => Some(
            "Fix the trust store problem above, then run `agile trust` to approve the script."
                .to_string(),
        ),
        _ => None,
    };
    let affected = if affected_tasks > 1 {
        format!(" (affects {affected_tasks} tasks)")
    } else {
        String::new()
    };
    Issue {
        location: location.clone(),
        code: ErrorCode::FormScriptFailed,
        message: format!(
            "Validation script \"{script}\" of form \"{form}\" could not run: {error}{affected}"
        ),
        column: 1,
        help,
        data: Some(IssueData::FormScriptFailed {
            form: form.to_string(),
            script: script.to_string(),
        }),
    }
}

#[cfg(test)]
#[path = "form_validation_tests.rs"]
mod tests;
