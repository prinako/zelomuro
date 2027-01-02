// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::collections::{BTreeSet, HashMap};

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TrackerRule {
    pub domain: String,
    #[serde(default)]
    pub category: String,
    #[serde(default)]
    pub list_name: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TrackerMatch {
    pub matched_domain: String,
    pub rule_domain: String,
    pub category: String,
    pub list_name: String,
    pub overridden: bool,
}

#[derive(Debug, Default)]
pub struct TrackerMatcher {
    /// Lowercase rule domain -> metadata
    rules: HashMap<String, (String, String)>,
    /// User allow-listed domains (lowercase)
    allow_overrides: BTreeSet<String>,
}

impl TrackerMatcher {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn load_json(&mut self, json: &str) -> Result<usize, String> {
        #[derive(Deserialize)]
        struct RulePack {
            #[serde(default)]
            rules: Vec<TrackerRule>,
            #[serde(default)]
            domains: Vec<String>,
            #[serde(default)]
            name: String,
        }

        let pack: RulePack = serde_json::from_str(json).map_err(|e| e.to_string())?;
        let mut next: HashMap<String, (String, String)> = HashMap::new();
        for r in pack.rules {
            let d = normalize_domain(&r.domain);
            if !d.is_empty() {
                let list = if r.list_name.is_empty() {
                    pack.name.clone()
                } else {
                    r.list_name
                };
                next.insert(d, (r.category, list));
            }
        }
        for d in pack.domains {
            let norm = normalize_domain(&d);
            if !norm.is_empty() {
                next.entry(norm)
                    .or_insert_with(|| ("tracker".to_string(), pack.name.clone()));
            }
        }
        if next.is_empty() {
            return Err("rule pack contains zero valid domains".into());
        }
        let count = next.len();
        self.rules = next;
        Ok(count)
    }

    pub fn rule_count(&self) -> usize {
        self.rules.len()
    }

    pub fn set_allow_overrides<I, S>(&mut self, domains: I)
    where
        I: IntoIterator<Item = S>,
        S: AsRef<str>,
    {
        self.allow_overrides = domains
            .into_iter()
            .map(|s| normalize_domain(s.as_ref()))
            .filter(|s| !s.is_empty())
            .collect();
    }

    /// Strict label-boundary suffix matching (`domain == rule || domain.ends_with(".rule")`).
    pub fn match_domain(&self, raw_domain: &str) -> Option<TrackerMatch> {
        let domain = normalize_domain(raw_domain);
        if domain.is_empty() {
            return None;
        }
        let mut candidate = domain.as_str();
        loop {
            if let Some((category, list_name)) = self.rules.get(candidate) {
                let overridden = self.is_allowed(&domain);
                let rule_domain = candidate.to_string();
                return Some(TrackerMatch {
                    matched_domain: domain,
                    rule_domain,
                    category: category.clone(),
                    list_name: list_name.clone(),
                    overridden,
                });
            }
            match candidate.find('.') {
                Some(idx) => candidate = &candidate[idx + 1..],
                None => return None,
            }
        }
    }

    fn is_allowed(&self, domain: &str) -> bool {
        let mut candidate = domain;
        loop {
            if self.allow_overrides.contains(candidate) {
                return true;
            }
            match candidate.find('.') {
                Some(idx) => candidate = &candidate[idx + 1..],
                None => return false,
            }
        }
    }
}

fn normalize_domain(input: &str) -> String {
    input.trim().trim_end_matches('.').to_ascii_lowercase()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn matches_exact_label_boundary_and_respects_overrides() {
        let mut m = TrackerMatcher::new();
        let count = m
            .load_json(r#"{"name":"test","rules":[{"domain":"ads.example.com","category":"ads"}]}"#)
            .unwrap();
        assert_eq!(count, 1);

        assert!(m.match_domain("ads.example.com").is_some());
        assert!(m.match_domain("SUB.ADS.EXAMPLE.COM.").is_some());
        assert!(m.match_domain("notads.example.com").is_none());

        m.set_allow_overrides(["sub.ads.example.com"]);
        let hit = m.match_domain("sub.ads.example.com").unwrap();
        assert!(hit.overridden);
        assert!(!m.match_domain("ads.example.com").unwrap().overridden);
    }

    #[test]
    fn invalid_json_preserves_existing_rules() {
        let mut m = TrackerMatcher::new();
        m.load_json(r#"{"name":"good","domains":["track.test"]}"#)
            .unwrap();
        assert!(m.load_json("{invalid").is_err());
        assert_eq!(m.rule_count(), 1);
        assert!(m.match_domain("track.test").is_some());
    }
}
