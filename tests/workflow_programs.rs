//! The workflows install what they call: each `$LIB_` name is defined, `cpanm` and `pytest` are installed in an earlier step, and each Java job has the setup-java step.
#![cfg(test)]
use std::fs;
use std::path::PathBuf;

/// A job: its name and the lines of its text.
fn jobs(text: &str) -> Vec<(String, Vec<String>)> {
    let mut out: Vec<(String, Vec<String>)> = Vec::new();
    let mut in_jobs = false;
    for line in text.lines() {
        if line.starts_with("jobs:") {
            in_jobs = true;
            continue;
        }
        if !in_jobs {
            continue;
        }
        if line.starts_with("  ") && !line.starts_with("   ") && line.trim_end().ends_with(':') {
            out.push((line.trim().trim_end_matches(':').to_string(), Vec::new()));
        } else if let Some(last) = out.last_mut() {
            last.1.push(line.to_string());
        }
    }
    out
}

/// The text of a workflow before its `jobs:` line.
fn header(text: &str) -> &str {
    text.split("\njobs:").next().unwrap_or(text)
}

fn is_comment(line: &str) -> bool {
    line.trim_start().starts_with('#')
}

/// Each `LIB_` name used but not defined as a key in the file.
fn undefined_lib_names(text: &str) -> Vec<String> {
    let mut bad = Vec::new();
    let mut rest = text;
    let lines: Vec<&str> = text.lines().filter(|l| !is_comment(l)).collect();
    let body = lines.join("\n");
    rest = if body.is_empty() { rest } else { &body };
    let bytes = rest.as_bytes();
    let mut i = 0;
    while let Some(pos) = rest[i..].find("LIB_") {
        let start = i + pos;
        let mut end = start + 4;
        while end < bytes.len()
            && (bytes[end].is_ascii_uppercase()
                || bytes[end].is_ascii_digit()
                || bytes[end] == b'_')
        {
            end += 1;
        }
        let name = &rest[start..end];
        let defined = rest
            .lines()
            .any(|l| l.trim_start().starts_with(&format!("{name}:")));
        if !defined && !bad.iter().any(|b| b == name) {
            bad.push(name.to_string());
        }
        i = end;
    }
    bad
}

/// Problems of one job: a program that is called before a step installs it.
fn job_problems(job: &str, lines: &[String]) -> Vec<String> {
    let mut problems = Vec::new();
    let code: Vec<&String> = lines.iter().filter(|l| !is_comment(l)).collect();
    let find = |pred: &dyn Fn(&str) -> bool| code.iter().position(|l| pred(l));
    let first_call = |word: &str| {
        find(&|l: &str| {
            let t = l.trim_start();
            !t.contains("pip install")
                && !t.contains("install -y")
                && !t.starts_with("- name:")
                && !t.starts_with("name:")
                && l.split(|c: char| !c.is_alphanumeric() && c != '-' && c != '_')
                    .any(|w| w == word)
        })
    };
    if let Some(call) = first_call("cpanm") {
        let install = find(&|l: &str| l.contains("install -y cpanminus"));
        let env = find(&|l: &str| l.contains("PERL5LIB=") && l.contains("GITHUB_ENV"));
        match (install, env) {
            (Some(a), Some(b)) if a < call && b < call => {}
            _ => problems.push(format!(
                "{job}: cpanm is called before it is installed with PERL5LIB"
            )),
        }
    }
    if let Some(call) = first_call("pytest") {
        match find(&|l: &str| l.contains("pip install") && l.contains("pytest")) {
            Some(a) if a < call => {}
            _ => problems.push(format!("{job}: pytest is called before it is installed")),
        }
    }
    let java_call = ["javac", "java", "mvn", "jar.sh"]
        .iter()
        .filter_map(|w| first_call(w))
        .min();
    if let Some(call) = java_call {
        match find(&|l: &str| l.contains("actions/setup-java@")) {
            Some(a) if a < call => {}
            _ => problems.push(format!("{job}: Java is used before the setup-java step")),
        }
    }
    problems
}

fn workflow_problems(name: &str, text: &str) -> Vec<String> {
    let mut problems: Vec<String> = undefined_lib_names(text)
        .into_iter()
        .map(|n| format!("{name}: {n} is used and not defined"))
        .collect();
    let _ = header(text);
    for (job, lines) in jobs(text) {
        problems.extend(job_problems(&format!("{name}/{job}"), &lines));
    }
    problems
}

#[test]
fn every_workflow_installs_what_it_calls() {
    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join(".github/workflows");
    if !root.is_dir() {
        eprintln!("no .github/workflows folder here (unpacked crate): skipped");
        return;
    }
    let mut all = Vec::new();
    for entry in fs::read_dir(&root).expect("workflow folder") {
        let path = entry.expect("entry").path();
        if path.extension().is_some_and(|e| e == "yml") {
            let text = fs::read_to_string(&path).expect("workflow file");
            let name = path
                .file_name()
                .expect("name")
                .to_string_lossy()
                .into_owned();
            all.extend(workflow_problems(&name, &text));
        }
    }
    assert_eq!(all.len(), 0, "{all:#?}");
}

#[test]
fn an_undefined_lib_name_fails_and_is_named() {
    let text = "env:\n  LIB_A: x\njobs:\n  a:\n    steps:\n      - run: echo \"$LIB_A $LIB_B\"\n";
    assert_eq!(undefined_lib_names(text), vec!["LIB_B".to_string()]);
}

#[test]
fn a_job_with_cpanm_and_no_install_fails() {
    let text = "jobs:\n  a:\n    steps:\n      - run: cpanm Foo\n";
    assert_eq!(workflow_problems("x.yml", text).len(), 1);
    let ok = "jobs:\n  a:\n    steps:\n      - run: |\n          sudo apt-get install -y cpanminus\n          echo \"PERL5LIB=$HOME/p\" >> \"$GITHUB_ENV\"\n      - run: cpanm Foo\n";
    assert_eq!(workflow_problems("x.yml", ok).len(), 0);
}

#[test]
fn a_java_job_without_setup_java_fails() {
    let text = "jobs:\n  a:\n    steps:\n      - run: javac A.java\n";
    assert_eq!(workflow_problems("x.yml", text).len(), 1);
    let ok = "jobs:\n  a:\n    steps:\n      - uses: actions/setup-java@b6effb05e454b25005698d916606bdc6ffcbf961 # v5\n      - run: javac A.java\n";
    assert_eq!(workflow_problems("x.yml", ok).len(), 0);
}
