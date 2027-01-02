// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct DiscreteOpEvent {
    pub t: i64,
    pub duration_ms: i64,
    pub op: String,
    pub uid: i32,
    pub pkg: String,
    pub attr: Option<String>,
    pub state: String,
    pub result: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HistoricalOpCount {
    pub span_from: i64,
    pub span_to: i64,
    pub uid: i32,
    pub pkg: String,
    pub op: String,
    pub fg: i64,
    pub bg: i64,
    pub fg_rejected: i64,
    pub bg_rejected: i64,
    pub duration_ms: i64,
}

/// Parses `dumpsys appops --include-discrete 0` output into structured per-access records.
pub fn parse_appops_discrete(dump: &str) -> Vec<DiscreteOpEvent> {
    let mut out = Vec::new();
    let mut current_uid: i32 = -1;
    let mut current_pkg = String::new();
    let mut current_op = String::new();
    let mut current_attr: Option<String> = None;

    for raw in dump.lines() {
        let line = raw.trim();
        if let Some(rest) = line.strip_prefix("Uid ") {
            let num = rest
                .trim_end_matches(':')
                .split(':')
                .next()
                .unwrap_or("")
                .trim();
            if let Ok(uid) = num.parse::<i32>() {
                current_uid = uid;
                current_pkg.clear();
                current_op.clear();
                current_attr = None;
            }
            continue;
        }
        if let Some(rest) = line.strip_prefix("Package ") {
            current_pkg = rest.trim_end_matches(':').trim().to_string();
            current_op.clear();
            current_attr = None;
            continue;
        }
        if let Some(rest) = line.strip_prefix("Operation ") {
            current_op = rest.trim_end_matches(':').trim().to_string();
            current_attr = None;
            continue;
        }
        if let Some(rest) = line.strip_prefix("AttributionTag ") {
            let tag = rest.trim_end_matches(':').trim();
            current_attr = if tag == "null" || tag.is_empty() {
                None
            } else {
                Some(tag.to_string())
            };
            continue;
        }
        if current_uid >= 0 && !current_pkg.is_empty() && !current_op.is_empty() {
            if let Some(t) = extract_bracket_val(line, "Access: [") {
                let state = t.split('-').next().unwrap_or("unknown").to_string();
                let result = if line.contains("rejected") {
                    "rejected"
                } else {
                    "allowed"
                }
                .to_string();
                let ts = extract_epoch_ms(line).unwrap_or(0);
                let dur = extract_duration_ms(line).unwrap_or(0);
                if ts > 0 {
                    out.push(DiscreteOpEvent {
                        t: ts,
                        duration_ms: dur,
                        op: current_op.clone(),
                        uid: current_uid,
                        pkg: current_pkg.clone(),
                        attr: current_attr.clone(),
                        state,
                        result,
                    });
                }
            }
        }
    }
    out
}

/// Parses `dumpsys appops --history` coarse buckets (including OEM `vendor:*` ops).
pub fn parse_appops_history(dump: &str) -> Vec<HistoricalOpCount> {
    let mut out = Vec::new();
    let mut span_from = 0i64;
    let mut span_to = 0i64;
    let mut current_uid = -1i32;
    let mut current_pkg = String::new();
    let mut pending: Option<HistoricalOpCount> = None;

    let flush = |pending: &mut Option<HistoricalOpCount>, out: &mut Vec<HistoricalOpCount>| {
        if let Some(p) = pending.take() {
            if p.fg > 0 || p.bg > 0 || p.fg_rejected > 0 || p.bg_rejected > 0 {
                out.push(p);
            }
        }
    };

    for raw in dump.lines() {
        let line = raw.trim();
        if line.contains("Historical AppOps") {
            continue;
        }
        if let Some(rest) = line.strip_prefix("beginTime=") {
            if let Some((b, e)) = rest.split_once("endTime=") {
                span_from = parse_i64_prefix(b.trim()).unwrap_or(0);
                span_to = parse_i64_prefix(e.trim()).unwrap_or(0);
            }
            continue;
        }
        if let Some(rest) = line.strip_prefix("Uid ") {
            flush(&mut pending, &mut out);
            let id = rest.trim_end_matches(':').trim();
            if let Ok(u) = id.parse::<i32>() {
                current_uid = u;
            }
            continue;
        }
        if let Some(rest) = line.strip_prefix("Package ") {
            flush(&mut pending, &mut out);
            current_pkg = rest.trim_end_matches(':').trim().to_string();
            continue;
        }
        if let Some(rest) = line.strip_prefix("Op ") {
            flush(&mut pending, &mut out);
            let current_op = rest.trim_end_matches(':').trim().to_string();
            if current_uid >= 0 && !current_pkg.is_empty() && !current_op.is_empty() {
                pending = Some(HistoricalOpCount {
                    span_from,
                    span_to,
                    uid: current_uid,
                    pkg: current_pkg.clone(),
                    op: current_op,
                    fg: 0,
                    bg: 0,
                    fg_rejected: 0,
                    bg_rejected: 0,
                    duration_ms: 0,
                });
            }
            continue;
        }
        if let Some(ref mut p) = pending {
            let is_bg = line.starts_with("bg-") || line.starts_with("cached-");
            if let Some(c) = extract_kv_i64(line, "accessCount=") {
                if is_bg {
                    p.bg += c;
                } else {
                    p.fg += c;
                }
            }
            if let Some(c) = extract_kv_i64(line, "rejectCount=") {
                if is_bg {
                    p.bg_rejected += c;
                } else {
                    p.fg_rejected += c;
                }
            }
            if let Some(d) = extract_kv_i64(line, "accessDuration=") {
                p.duration_ms += d;
            }
        }
    }
    flush(&mut pending, &mut out);
    out
}

/// Checks `dumpsys media_projection` output to detect active screen capture sessions.
pub fn parse_media_projection_active(dump: &str) -> Vec<String> {
    let mut pkgs = Vec::new();
    for line in dump.lines() {
        let trimmed = line.trim();
        if let Some(idx) = trimmed.find("packageName=") {
            let rest = &trimmed[idx + "packageName=".len()..];
            let pkg = rest
                .split(|c: char| c.is_whitespace() || c == ',' || c == ')')
                .next()
                .unwrap_or("");
            if !pkg.is_empty() && !pkgs.contains(&pkg.to_string()) {
                pkgs.push(pkg.to_string());
            }
        }
    }
    pkgs
}

fn extract_bracket_val<'a>(line: &'a str, marker: &str) -> Option<&'a str> {
    let start = line.find(marker)? + marker.len();
    let rest = &line[start..];
    let end = rest.find(']')?;
    Some(&rest[..end])
}

fn extract_epoch_ms(line: &str) -> Option<i64> {
    extract_kv_i64(line, "t=")
        .or_else(|| extract_kv_i64(line, "time="))
}

fn extract_duration_ms(line: &str) -> Option<i64> {
    extract_kv_i64(line, "d=")
        .or_else(|| extract_kv_i64(line, "duration="))
}

fn extract_kv_i64(line: &str, key: &str) -> Option<i64> {
    let idx = line.find(key)?;
    parse_i64_prefix(&line[idx + key.len()..])
}

fn parse_i64_prefix(s: &str) -> Option<i64> {
    let mut end = 0usize;
    let bytes = s.as_bytes();
    while end < bytes.len() && bytes[end].is_ascii_digit() {
        end += 1;
    }
    if end == 0 {
        return None;
    }
    s[..end].parse::<i64>().ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_discrete_and_history_appops() {
        let discrete = "\
Uid 10150:
  Package com.example.app:
    Operation FINE_LOCATION:
      AttributionTag map_sdk:
        Access: [bg-s] t=1700000000000 d=250
";
        let events = parse_appops_discrete(discrete);
        assert_eq!(events.len(), 1);
        assert_eq!(events[0].pkg, "com.example.app");
        assert_eq!(events[0].attr.as_deref(), Some("map_sdk"));
        assert_eq!(events[0].t, 1_700_000_000_000);

        let history = "\
beginTime=1000 endTime=5000
Uid 10150:
  Package com.example.app:
    Op COARSE_LOCATION:
      fg-s: accessCount=2 rejectCount=1 accessDuration=300
      bg-s: accessCount=5 rejectCount=3 accessDuration=900
";
        let counts = parse_appops_history(history);
        assert_eq!(counts.len(), 1);
        assert_eq!(counts[0].fg, 2);
        assert_eq!(counts[0].bg, 5);
        assert_eq!(counts[0].bg_rejected, 3);
    }

    #[test]
    fn parses_media_projection_packages() {
        let active = parse_media_projection_active("MediaProjection: (com.rec.app, packageName=com.rec.app)");
        assert_eq!(active, vec!["com.rec.app".to_string()]);
    }
}
