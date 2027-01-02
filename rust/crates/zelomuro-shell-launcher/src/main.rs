// SPDX-License-Identifier: Apache-2.0
// Memory-safe Rust rewrite of Jiumi's shell_launcher.c for dropping root (uid 0)
// to Android ADB shell identity (uid 2000, SELinux u:r:shell:s0) without following symlinks.

#[cfg(unix)]
mod unix_launcher;

/// Validates that `name` is a safe single-segment package directory name under `/data/local/tmp`.
pub fn is_safe_dirname(name: &str) -> bool {
    if name.is_empty() || name.len() > 255 || name.starts_with('.') {
        return false;
    }
    let bytes = name.as_bytes();
    for (i, &b) in bytes.iter().enumerate() {
        let valid = b.is_ascii_alphanumeric() || b == b'_' || b == b'.';
        if !valid {
            return false;
        }
        if b == b'.' && bytes.get(i + 1) == Some(&b'.') {
            return false;
        }
    }
    true
}

#[derive(Debug, PartialEq, Eq)]
pub struct LaunchArgs {
    pub prepare_dir: Option<String>,
    pub command: String,
}

/// Parses either:
/// - `<command>`
/// - `--prepare <pkg_dirname> <command>`
pub fn parse_args(args: &[String]) -> Option<LaunchArgs> {
    match args {
        [_, cmd] => Some(LaunchArgs {
            prepare_dir: None,
            command: cmd.clone(),
        }),
        [_, flag, dir, cmd] if flag == "--prepare" => Some(LaunchArgs {
            prepare_dir: Some(dir.clone()),
            command: cmd.clone(),
        }),
        _ => None,
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let Some(parsed) = parse_args(&args) else {
        std::process::exit(1);
    };

    #[cfg(unix)]
    {
        let code = unix_launcher::run(&parsed);
        std::process::exit(code);
    }

    #[cfg(not(unix))]
    {
        let _ = parsed;
        eprintln!("zelomuro shell: unsupported platform");
        std::process::exit(1);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn validates_safe_package_dirnames() {
        assert!(is_safe_dirname("online.prinako.zelomuro"));
        assert!(is_safe_dirname("com.example_app.v2"));
        assert!(!is_safe_dirname(""));
        assert!(!is_safe_dirname(".hidden"));
        assert!(!is_safe_dirname("a..b"));
        assert!(!is_safe_dirname("a/b"));
        assert!(!is_safe_dirname("../etc"));
        assert!(!is_safe_dirname("pkg;id"));
        assert!(!is_safe_dirname(&"a".repeat(256)));
        assert!(is_safe_dirname(&"a".repeat(255)));
    }

    #[test]
    fn parses_cli_arguments() {
        assert_eq!(
            parse_args(&["bin".into(), "echo hi".into()]),
            Some(LaunchArgs {
                prepare_dir: None,
                command: "echo hi".into(),
            })
        );
        assert_eq!(
            parse_args(&[
                "bin".into(),
                "--prepare".into(),
                "online.prinako.zelomuro".into(),
                "id".into(),
            ]),
            Some(LaunchArgs {
                prepare_dir: Some("online.prinako.zelomuro".into()),
                command: "id".into(),
            })
        );
        assert_eq!(parse_args(&["bin".into()]), None);
        assert_eq!(
            parse_args(&["bin".into(), "--bad".into(), "x".into(), "y".into()]),
            None
        );
    }
}
