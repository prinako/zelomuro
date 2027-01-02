// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::collections::{HashMap, HashSet};

use crate::store::AnalyticsStore;

const HOUR_MS: i64 = 3_600_000;

#[derive(Debug, Clone, Deserialize, Serialize, Default)]
pub struct AttentionRuleDef {
    pub id: String,
    #[serde(default)]
    pub notify: bool,
    #[serde(default)]
    pub kinds: Vec<String>,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
pub struct AttentionRules {
    #[serde(default = "default_freq")]
    #[serde(rename = "frequentPerHour")]
    pub frequent_per_hour: i64,
    #[serde(default = "default_sent_bg")]
    #[serde(rename = "sentInBackgroundBytes")]
    pub sent_in_background_bytes: i64,
    #[serde(default, rename = "frequentPerHourByCategory")]
    pub frequent_per_hour_by_category: HashMap<String, i64>,
    #[serde(default)]
    pub items: Vec<AttentionRuleDef>,
    #[serde(default, rename = "routineKinds")]
    pub routine_kinds: Vec<String>,
    #[serde(default, rename = "locationProviderCategories")]
    pub location_provider_categories: Vec<String>,
    #[serde(default, rename = "onBehalfAttributions")]
    pub on_behalf_attributions: Vec<String>,
}

fn default_freq() -> i64 {
    60
}

fn default_sent_bg() -> i64 {
    4096
}

impl Default for AttentionRules {
    fn default() -> Self {
        Self {
            frequent_per_hour: 60,
            sent_in_background_bytes: 4096,
            frequent_per_hour_by_category: HashMap::new(),
            items: Vec::new(),
            routine_kinds: vec!["system".into()],
            location_provider_categories: Vec::new(),
            on_behalf_attributions: vec!["fused_location_provider".into()],
        }
    }
}

impl AttentionRules {
    pub fn from_json(json: &str) -> Result<Self, String> {
        serde_json::from_str(json).map_err(|e| format!("invalid attention.json: {e}"))
    }

    pub fn should_notify(&self, rule_id: &str) -> bool {
        self.items
            .iter()
            .find(|i| i.id == rule_id)
            .map(|i| i.notify)
            .unwrap_or(rule_id != "background")
    }

    pub fn threshold_for(&self, op_or_category: &str) -> i64 {
        self.frequent_per_hour_by_category
            .get(op_or_category)
            .copied()
            .unwrap_or(self.frequent_per_hour)
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AttentionItem {
    pub rule_id: String, // sent_in_background | background | frequent | frequent_denied
    pub uid: i32,
    pub pkg: String,
    pub detail: String,
    pub count_or_bytes: i64,
    pub notify: bool,
    pub first_t: i64,
    pub last_t: i64,
}

fn is_unattended(state: &str, screen: bool) -> bool {
    !screen || state == "bg" || state == "cch" || state == "gone"
}

/// Evaluates all 4 Jiumi anomaly rules across `[from_ms, to_ms]`:
/// 1. `sent_in_background`: unattended upload >= `sent_in_background_bytes`
/// 2. `background`: access while bg/screen-off
/// 3. `frequent`: 60-min sliding-window allowed peak >= threshold
/// 4. `frequent_denied`: 60-min sliding-window rejected peak >= threshold
pub fn detect_attention_items(
    store: &AnalyticsStore,
    rules: &AttentionRules,
    from_ms: i64,
    to_ms: i64,
    excluded_pkgs: &HashSet<String>,
) -> Result<Vec<AttentionItem>, String> {
    let mut items = Vec::new();
    let on_behalf: HashSet<&str> = rules
        .on_behalf_attributions
        .iter()
        .map(|s| s.as_str())
        .collect();

    // 1. sent_in_background from connections
    let mut conn_stmt = store
        .conn
        .prepare(
            "SELECT uid, addr, port, t, end_t, sent_unattended FROM connection
             WHERE end_t >= ?1 AND t <= ?2 AND sent_unattended >= ?3",
        )
        .map_err(|e| e.to_string())?;
    let mut sent_by_uid: HashMap<i32, (i64, i64, i64, String)> = HashMap::new();
    let conn_rows = conn_stmt
        .query_map(
            rusqlite::params![from_ms, to_ms, rules.sent_in_background_bytes],
            |r| {
                Ok((
                    r.get::<_, i32>(0)?,
                    r.get::<_, String>(1)?,
                    r.get::<_, i32>(2)?,
                    r.get::<_, i64>(3)?,
                    r.get::<_, i64>(4)?,
                    r.get::<_, i64>(5)?,
                ))
            },
        )
        .map_err(|e| e.to_string())?;
    for row in conn_rows.map_while(Result::ok) {
        let (uid, addr, port, t, end_t, bytes) = row;
        let entry = sent_by_uid
            .entry(uid)
            .or_insert((0, t, end_t, format!("{addr}:{port}")));
        entry.0 += bytes;
        entry.1 = entry.1.min(t);
        entry.2 = entry.2.max(end_t);
    }
    for (uid, (bytes, first_t, last_t, detail)) in sent_by_uid {
        items.push(AttentionItem {
            rule_id: "sent_in_background".into(),
            uid,
            pkg: format!("uid:{uid}"),
            detail,
            count_or_bytes: bytes,
            notify: rules.should_notify("sent_in_background"),
            first_t,
            last_t,
        });
    }

    // 2, 3, 4 from access table
    let mut acc_stmt = store
        .conn
        .prepare(
            "SELECT t, op, uid, pkg, attr, count, state, screen, result FROM access
             WHERE end_t >= ?1 AND t <= ?2 ORDER BY t ASC",
        )
        .map_err(|e| e.to_string())?;

    let mut bg_counts: HashMap<(i32, String), (i64, i64, i64)> = HashMap::new();
    let mut allowed_series: HashMap<(i32, String, String), Vec<(i64, i64)>> = HashMap::new();
    let mut denied_series: HashMap<(i32, String, String), Vec<(i64, i64)>> = HashMap::new();

    let rows = acc_stmt
        .query_map(rusqlite::params![from_ms, to_ms], |r| {
            Ok((
                r.get::<_, i64>(0)?,
                r.get::<_, String>(1)?,
                r.get::<_, i32>(2)?,
                r.get::<_, Option<String>>(3)?.unwrap_or_default(),
                r.get::<_, Option<String>>(4)?.unwrap_or_default(),
                r.get::<_, i64>(5)?,
                r.get::<_, String>(6)?,
                r.get::<_, i32>(7)? != 0,
                r.get::<_, String>(8)?,
            ))
        })
        .map_err(|e| e.to_string())?;

    for row in rows.map_while(Result::ok) {
        let (t, op, uid, pkg, attr, count, state, screen, result) = row;
        if excluded_pkgs.contains(&pkg) || on_behalf.contains(attr.as_str()) {
            continue;
        }
        if is_unattended(&state, screen) && result != "rejected" {
            let e = bg_counts.entry((uid, pkg.clone())).or_insert((0, t, t));
            e.0 += count;
            e.1 = e.1.min(t);
            e.2 = e.2.max(t);
        }
        let key = (uid, pkg, op);
        if result == "rejected" {
            denied_series.entry(key).or_default().push((t, count));
        } else {
            allowed_series.entry(key).or_default().push((t, count));
        }
    }

    for ((uid, pkg), (c, first_t, last_t)) in bg_counts {
        items.push(AttentionItem {
            rule_id: "background".into(),
            uid,
            pkg,
            detail: "unattended_access".into(),
            count_or_bytes: c,
            notify: rules.should_notify("background"),
            first_t,
            last_t,
        });
    }

    for (rule_id, series_map) in [("frequent", allowed_series), ("frequent_denied", denied_series)] {
        for ((uid, pkg, op), events) in series_map {
            let threshold = rules.threshold_for(&op);
            let (peak, first_t, last_t) = sliding_hour_peak(&events);
            if peak >= threshold {
                items.push(AttentionItem {
                    rule_id: rule_id.into(),
                    uid,
                    pkg,
                    detail: op,
                    count_or_bytes: peak,
                    notify: rules.should_notify(rule_id),
                    first_t,
                    last_t,
                });
            }
        }
    }

    items.sort_by(|a, b| b.notify.cmp(&a.notify).then(b.count_or_bytes.cmp(&a.count_or_bytes)));
    Ok(items)
}

fn sliding_hour_peak(events: &[(i64, i64)]) -> (i64, i64, i64) {
    let mut left = 0usize;
    let mut sum = 0i64;
    let mut best = 0i64;
    let mut best_first = 0i64;
    let mut best_last = 0i64;
    for (right, &(ts, count)) in events.iter().enumerate() {
        sum += count;
        while left < right && ts - events[left].0 > HOUR_MS {
            sum -= events[left].1;
            left += 1;
        }
        if sum > best {
            best = sum;
            best_first = events[left].0;
            best_last = ts;
        }
    }
    (best, best_first, best_last)
}
