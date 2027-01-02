// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::collections::{HashMap, HashSet};

use crate::attention::{detect_attention_items, AttentionItem, AttentionRules};
use crate::rules::AccessRules;
use crate::store::AnalyticsStore;

const HOUR_MS: i64 = 3_600_000;
const DAY_MS: i64 = 86_400_000;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ReportRange {
    Session,
    Today,
    Week,
    Month,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TrendBucket {
    pub start_ms: i64,
    pub total: i64,
    pub background: i64,
    pub has_coverage: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct HeatmapCell {
    pub day_index: i32,
    pub hour: i32,
    pub count: i64,
    pub attention_count: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppSummary {
    pub uid: i32,
    pub pkg: String,
    pub total: i64,
    pub background: i64,
    pub rejected: i64,
    pub bytes_sent: i64,
    pub bytes_received: i64,
    pub is_routine_system: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GroupSummary {
    pub group_id: String,
    pub total: i64,
    pub background: i64,
    pub app_count: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TimelineItem {
    pub t: i64,
    pub kind: String, // access | call | connection | dns | process_start | monitor_event
    pub uid: i32,
    pub pkg: String,
    pub summary: String,
    pub state: String,
    pub screen: bool,
    pub result: String,
    pub count: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct OverviewReport {
    pub range: ReportRange,
    pub from_ms: i64,
    pub to_ms: i64,
    pub total_accesses: i64,
    pub background_accesses: i64,
    pub average_per_bucket: f64,
    pub peak_bucket: i64,
    pub trends: Vec<TrendBucket>,
    pub heatmap: Vec<HeatmapCell>,
    pub top_apps: Vec<AppSummary>,
    pub by_group: Vec<GroupSummary>,
    pub attention: Vec<AttentionItem>,
}

pub fn build_overview_report(
    store: &AnalyticsStore,
    access_rules: &AccessRules,
    attention_rules: &AttentionRules,
    range: ReportRange,
    now_ms: i64,
    excluded_pkgs: &HashSet<String>,
) -> Result<OverviewReport, String> {
    let (from_ms, bucket_ms) = match range {
        ReportRange::Session => {
            let start = store
                .latest_session_start()?
                .unwrap_or(now_ms - HOUR_MS)
                .max(now_ms - 31 * DAY_MS);
            let span = (now_ms - start).max(HOUR_MS);
            let b = if span > 3 * DAY_MS { DAY_MS } else { HOUR_MS };
            (start, b)
        }
        ReportRange::Today => {
            let day_start = now_ms - (now_ms % DAY_MS);
            (day_start, HOUR_MS)
        }
        ReportRange::Week => (now_ms - 7 * DAY_MS, DAY_MS),
        ReportRange::Month => (now_ms - 30 * DAY_MS, DAY_MS),
    };

    let mut total_accesses = 0i64;
    let mut background_accesses = 0i64;
    let mut trend_map: HashMap<i64, (i64, i64)> = HashMap::new();
    let mut heatmap_map: HashMap<(i32, i32), i64> = HashMap::new();
    let mut app_map: HashMap<(i32, String), AppSummary> = HashMap::new();
    let mut group_counts: HashMap<String, (i64, i64, HashSet<i32>)> = HashMap::new();

    let mut stmt = store
        .conn
        .prepare(
            "SELECT t, op, uid, pkg, count, state, screen, result FROM access
             WHERE end_t >= ?1 AND t <= ?2",
        )
        .map_err(|e| e.to_string())?;
    let rows = stmt
        .query_map(rusqlite::params![from_ms, now_ms], |r| {
            Ok((
                r.get::<_, i64>(0)?,
                r.get::<_, String>(1)?,
                r.get::<_, i32>(2)?,
                r.get::<_, Option<String>>(3)?.unwrap_or_default(),
                r.get::<_, i64>(4)?,
                r.get::<_, String>(5)?,
                r.get::<_, i32>(6)? != 0,
                r.get::<_, String>(7)?,
            ))
        })
        .map_err(|e| e.to_string())?;

    for row in rows.map_while(Result::ok) {
        let (t, op, uid, pkg, count, state, screen, result) = row;
        if excluded_pkgs.contains(&pkg) {
            continue;
        }
        let is_bg = !screen || state == "bg" || state == "cch" || state == "gone";
        let is_rejected = result == "rejected";

        total_accesses += count;
        if is_bg {
            background_accesses += count;
        }

        let bucket_key = ((t - from_ms).max(0) / bucket_ms) * bucket_ms + from_ms;
        let tb = trend_map.entry(bucket_key).or_insert((0, 0));
        tb.0 += count;
        if is_bg {
            tb.1 += count;
        }

        let day_idx = ((t - from_ms).max(0) / DAY_MS) as i32;
        let hour = ((t % DAY_MS).max(0) / HOUR_MS) as i32;
        *heatmap_map.entry((day_idx, hour)).or_insert(0) += count;

        let app = app_map.entry((uid, pkg.clone())).or_insert_with(|| AppSummary {
            uid,
            pkg: pkg.clone(),
            total: 0,
            background: 0,
            rejected: 0,
            bytes_sent: 0,
            bytes_received: 0,
            is_routine_system: uid < 10000,
        });
        app.total += count;
        if is_bg {
            app.background += count;
        }
        if is_rejected {
            app.rejected += count;
        }

        let cat = access_rules.category_for_op(&op).unwrap_or("other");
        let gid = access_rules.group_for_category(cat).unwrap_or("other");
        let gc = group_counts
            .entry(gid.to_string())
            .or_insert_with(|| (0, 0, HashSet::new()));
        gc.0 += count;
        if is_bg {
            gc.1 += count;
        }
        gc.2.insert(uid);
    }

    // Merge network byte counts into app summaries
    let mut cstmt = store
        .conn
        .prepare("SELECT uid, sent, received FROM connection WHERE end_t >= ?1 AND t <= ?2")
        .map_err(|e| e.to_string())?;
    let crows = cstmt
        .query_map(rusqlite::params![from_ms, now_ms], |r| {
            Ok((r.get::<_, i32>(0)?, r.get::<_, i64>(1)?, r.get::<_, i64>(2)?))
        })
        .map_err(|e| e.to_string())?;
    for row in crows.map_while(Result::ok) {
        let (uid, sent, recv) = row;
        if let Some(app) = app_map.values_mut().find(|a| a.uid == uid) {
            app.bytes_sent += sent;
            app.bytes_received += recv;
        }
    }

    let mut trends = Vec::new();
    let mut cursor = from_ms;
    while cursor <= now_ms {
        let (total, background) = trend_map.get(&cursor).copied().unwrap_or((0, 0));
        trends.push(TrendBucket {
            start_ms: cursor,
            total,
            background,
            has_coverage: total > 0,
        });
        cursor += bucket_ms;
    }

    let peak_bucket = trends.iter().map(|t| t.total).max().unwrap_or(0);
    let average_per_bucket = if trends.is_empty() {
        0.0
    } else {
        total_accesses as f64 / trends.len() as f64
    };

    let attention = detect_attention_items(store, attention_rules, from_ms, now_ms, excluded_pkgs)?;
    let mut attn_cells: HashMap<(i32, i32), i64> = HashMap::new();
    for item in &attention {
        let day_idx = ((item.last_t - from_ms).max(0) / DAY_MS) as i32;
        let hour = ((item.last_t % DAY_MS).max(0) / HOUR_MS) as i32;
        *attn_cells.entry((day_idx, hour)).or_insert(0) += 1;
    }

    let mut heatmap: Vec<HeatmapCell> = heatmap_map
        .into_iter()
        .map(|((day_index, hour), count)| HeatmapCell {
            day_index,
            hour,
            count,
            attention_count: attn_cells.get(&(day_index, hour)).copied().unwrap_or(0),
        })
        .collect();
    heatmap.sort_by_key(|c| (c.day_index, c.hour));

    let mut top_apps: Vec<AppSummary> = app_map.into_values().collect();
    top_apps.sort_by(|a, b| b.total.cmp(&a.total));

    let mut by_group: Vec<GroupSummary> = group_counts
        .into_iter()
        .map(|(group_id, (total, background, uids))| GroupSummary {
            group_id,
            total,
            background,
            app_count: uids.len(),
        })
        .collect();
    by_group.sort_by(|a, b| b.total.cmp(&a.total));

    Ok(OverviewReport {
        range,
        from_ms,
        to_ms: now_ms,
        total_accesses,
        background_accesses,
        average_per_bucket,
        peak_bucket,
        trends,
        heatmap,
        top_apps,
        by_group,
        attention,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::store::{AccessRow, ConnectionRow};

    #[test]
    fn builds_overview_report_and_detects_anomalies() {
        let store = AnalyticsStore::open_in_memory().unwrap();
        let now = 1_700_000_000_000i64;
        store.start_session(now - HOUR_MS).unwrap();

        for i in 0..12 {
            store
                .insert_access(&AccessRow {
                    t: now - i * 1_000,
                    end_t: now - i * 1_000,
                    op: "READ_CLIPBOARD".into(),
                    uid: 10150,
                    pkg: "com.suspect.app".into(),
                    attr: "".into(),
                    count: 1,
                    state: "bg".into(),
                    screen: false,
                    result: "allowed".into(),
                    proxied: false,
                    source: "live".into(),
                })
                .unwrap();
        }
        store
            .insert_connection(&ConnectionRow {
                t: now - 5_000,
                end_t: now - 1_000,
                uid: 10150,
                proto: "tcp".into(),
                addr: "198.51.100.10".into(),
                port: 443,
                count: 2,
                state: "bg".into(),
                screen: false,
                sent: 10_000,
                received: 500,
                sent_unattended: 10_000,
            })
            .unwrap();

        let access_rules = AccessRules::from_json(
            r#"{"groups":[{"id":"clipboard","categories":["clipboard"]}],"categories":[{"id":"clipboard","ops":["READ_CLIPBOARD"]}]}"#,
        )
        .unwrap();
        let attn_rules = AttentionRules::from_json(
            r#"{"frequentPerHour":60,"sentInBackgroundBytes":4096,"frequentPerHourByCategory":{"READ_CLIPBOARD":10},"items":[{"id":"sent_in_background","notify":true},{"id":"frequent","notify":true},{"id":"background","notify":false}]}"#,
        )
        .unwrap();

        let report = build_overview_report(
            &store,
            &access_rules,
            &attn_rules,
            ReportRange::Today,
            now,
            &HashSet::new(),
        )
        .unwrap();
        assert_eq!(report.total_accesses, 12);
        assert_eq!(report.background_accesses, 12);
        assert!(report.attention.iter().any(|a| a.rule_id == "sent_in_background"));
        assert!(report.attention.iter().any(|a| a.rule_id == "frequent"));
        assert_eq!(report.by_group[0].group_id, "clipboard");
    }
}
