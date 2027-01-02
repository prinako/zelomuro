// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ProcStartEvent {
    pub t: i64,
    pub pid: i32,
    pub uid: i32,
    pub process: String,
    pub reason: String,
    pub component: String,
}

/// Zero-regex parser for `logcat -b events -v epoch -T 1 am_proc_start:I *:S`.
/// Example line:
/// `1794279187.669  639  677 I am_proc_start: [0,3599,10150,com.example,service,{com.example/.Sync}]`
pub fn parse_am_proc_start_line(line: &str) -> Option<ProcStartEvent> {
    let trimmed = line.trim();
    let marker = "am_proc_start: [";
    let marker_idx = trimmed.find(marker)?;

    // Parse leading epoch seconds.millis
    let first_ws = trimmed.find(|c: char| c.is_whitespace())?;
    let epoch_tok = &trimmed[..first_ws];
    let (sec_s, ms_s) = epoch_tok.split_once('.')?;
    if ms_s.len() < 3 {
        return None;
    }
    let sec = sec_s.parse::<i64>().ok()?;
    let ms = ms_s[..3].parse::<i64>().ok()?;
    let t = sec.checked_mul(1000)?.checked_add(ms)?;

    let body_start = marker_idx + marker.len();
    let body_end = trimmed.rfind(']')?;
    if body_end <= body_start {
        return None;
    }
    let body = &trimmed[body_start..body_end];
    let mut parts = body.splitn(6, ',');
    let _user_id = parts.next()?;
    let pid = parts.next()?.trim().parse::<i32>().ok()?;
    let uid = parts.next()?.trim().parse::<i32>().ok()?;
    let process = parts.next()?.trim().to_string();
    let reason = parts.next()?.trim().to_string();
    let component = parts
        .next()
        .unwrap_or("")
        .trim()
        .trim_matches(|c| c == '{' || c == '}')
        .to_string();

    if process.is_empty() {
        return None;
    }

    Some(ProcStartEvent {
        t,
        pid,
        uid,
        process,
        reason,
        component,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_valid_am_proc_start() {
        let line = "1794279187.669  639  677 I am_proc_start: [0,3599,10150,com.example,service,{com.example/.Sync}]";
        let ev = parse_am_proc_start_line(line).unwrap();
        assert_eq!(ev.t, 1_794_279_187_669);
        assert_eq!(ev.pid, 3599);
        assert_eq!(ev.uid, 10150);
        assert_eq!(ev.process, "com.example");
        assert_eq!(ev.reason, "service");
        assert_eq!(ev.component, "com.example/.Sync");
    }

    #[test]
    fn ignores_non_matching_lines() {
        assert!(parse_am_proc_start_line("--------- beginning of events").is_none());
    }
}
