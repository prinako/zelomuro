// SPDX-License-Identifier: Apache-2.0
use serde::{Deserialize, Serialize};
use std::collections::{HashMap, HashSet};

#[derive(Debug, Clone, Deserialize, Serialize, Default)]
pub struct AccessGroup {
    pub id: String,
    #[serde(default)]
    pub icon: String,
    #[serde(default)]
    pub categories: Vec<String>,
}

#[derive(Debug, Clone, Deserialize, Serialize, Default)]
pub struct AccessCategory {
    pub id: String,
    #[serde(default)]
    pub ops: Vec<String>,
    #[serde(default)]
    pub calls: Vec<String>,
    #[serde(default, rename = "recordedAs")]
    pub recorded_as: Vec<String>,
}

#[derive(Debug, Clone, Deserialize, Serialize, Default)]
pub struct AccessRules {
    #[serde(default, rename = "providerOperations")]
    pub provider_operations: HashMap<String, String>,
    #[serde(default)]
    pub groups: Vec<AccessGroup>,
    #[serde(default)]
    pub categories: Vec<AccessCategory>,
    #[serde(default, rename = "checkedOps")]
    pub checked_ops: Vec<String>,
    #[serde(default, rename = "activeOnlyOps")]
    pub active_only_ops: Vec<String>,
    #[serde(default, rename = "callConfirmedOps")]
    pub call_confirmed_ops: Vec<String>,
}

impl AccessRules {
    pub fn from_json(json: &str) -> Result<Self, String> {
        serde_json::from_str(json).map_err(|e| format!("invalid access_categories.json: {e}"))
    }

    pub fn category_for_op(&self, op: &str) -> Option<&str> {
        self.categories
            .iter()
            .find(|c| c.ops.iter().any(|o| o == op))
            .map(|c| c.id.as_str())
    }

    pub fn category_for_call(&self, iface: &str, method: &str) -> Option<&str> {
        let needle = format!("{iface}.{method}");
        self.categories
            .iter()
            .find(|c| c.calls.iter().any(|call| call == &needle))
            .map(|c| c.id.as_str())
    }

    pub fn group_for_category(&self, category_id: &str) -> Option<&str> {
        self.groups
            .iter()
            .find(|g| g.categories.iter().any(|c| c == category_id))
            .map(|g| g.id.as_str())
    }

    pub fn selected_call_set(&self) -> HashSet<String> {
        self.categories
            .iter()
            .flat_map(|c| c.calls.iter().cloned())
            .collect()
    }
}

#[derive(Debug, Clone, Deserialize, Serialize, Default)]
pub struct ManageRules {
    #[serde(default, rename = "sharedUsers")]
    pub shared_users: Vec<String>,
    #[serde(default, rename = "corePackages")]
    pub core_packages: Vec<String>,
    #[serde(default, rename = "protectedPackages")]
    pub protected_packages: Vec<String>,
    #[serde(default, rename = "cautionPackages")]
    pub caution_packages: Vec<String>,
    #[serde(default, rename = "cautionPrefixes")]
    pub caution_prefixes: Vec<String>,
}

impl ManageRules {
    pub fn from_json(json: &str) -> Result<Self, String> {
        serde_json::from_str(json).map_err(|e| format!("invalid manage.json: {e}"))
    }

    pub fn is_protected(&self, pkg: &str) -> bool {
        self.core_packages.iter().any(|p| p == pkg)
            || self.protected_packages.iter().any(|p| p == pkg)
    }

    pub fn is_caution(&self, pkg: &str) -> bool {
        self.caution_packages.iter().any(|p| p == pkg)
            || self.caution_prefixes.iter().any(|pfx| pkg.starts_with(pfx))
    }
}
