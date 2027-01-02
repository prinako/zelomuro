// SPDX-License-Identifier: Apache-2.0
/// SQLite schema mirroring all 11 Jiumi tables plus indices for fast 30-day queries.
pub const SCHEMA_SQL: &str = r#"
CREATE TABLE IF NOT EXISTS access (
    t INTEGER NOT NULL,
    end_t INTEGER NOT NULL,
    op TEXT NOT NULL,
    uid INTEGER NOT NULL,
    pkg TEXT,
    attr TEXT,
    count INTEGER NOT NULL DEFAULT 1,
    state TEXT NOT NULL,
    screen INTEGER NOT NULL,
    result TEXT NOT NULL,
    proxied INTEGER NOT NULL DEFAULT 0,
    source TEXT NOT NULL DEFAULT 'live',
    UNIQUE(t, op, uid, pkg, attr, source)
);
CREATE INDEX IF NOT EXISTS access_time ON access(t);
CREATE INDEX IF NOT EXISTS access_uid ON access(uid, t);

CREATE TABLE IF NOT EXISTS call (
    t INTEGER NOT NULL,
    end_t INTEGER NOT NULL,
    uid INTEGER NOT NULL,
    pid INTEGER NOT NULL,
    process TEXT,
    iface TEXT NOT NULL,
    method TEXT NOT NULL,
    count INTEGER NOT NULL DEFAULT 1,
    state TEXT NOT NULL,
    screen INTEGER NOT NULL,
    thread TEXT,
    UNIQUE(t, uid, process, thread, iface, method)
);
CREATE INDEX IF NOT EXISTS call_uid ON call(uid, t);
CREATE INDEX IF NOT EXISTS call_time ON call(t);

CREATE TABLE IF NOT EXISTS connection (
    t INTEGER NOT NULL,
    end_t INTEGER NOT NULL,
    uid INTEGER NOT NULL,
    proto TEXT NOT NULL,
    addr TEXT NOT NULL,
    port INTEGER NOT NULL,
    count INTEGER NOT NULL DEFAULT 1,
    state TEXT NOT NULL,
    screen INTEGER NOT NULL,
    sent INTEGER NOT NULL DEFAULT 0,
    received INTEGER NOT NULL DEFAULT 0,
    sent_unattended INTEGER NOT NULL DEFAULT 0,
    UNIQUE(t, uid, proto, addr, port)
);
CREATE INDEX IF NOT EXISTS connection_uid ON connection(uid, t);
CREATE INDEX IF NOT EXISTS connection_time ON connection(t);

CREATE TABLE IF NOT EXISTS dns (
    t INTEGER NOT NULL,
    end_t INTEGER NOT NULL,
    uid INTEGER NOT NULL,
    domain TEXT NOT NULL,
    qtype INTEGER NOT NULL DEFAULT 1,
    answers TEXT NOT NULL DEFAULT '',
    rcode INTEGER NOT NULL DEFAULT 0,
    count INTEGER NOT NULL DEFAULT 1
);
CREATE INDEX IF NOT EXISTS dns_uid ON dns(uid, t);
CREATE INDEX IF NOT EXISTS dns_time ON dns(t);

CREATE TABLE IF NOT EXISTS process_start (
    t INTEGER NOT NULL,
    pid INTEGER NOT NULL,
    uid INTEGER NOT NULL,
    process TEXT NOT NULL,
    reason TEXT NOT NULL,
    component TEXT NOT NULL,
    UNIQUE(t, pid)
);
CREATE INDEX IF NOT EXISTS process_uid ON process_start(uid, t);
CREATE INDEX IF NOT EXISTS process_time ON process_start(t);

CREATE TABLE IF NOT EXISTS op_history (
    span_from INTEGER NOT NULL,
    span_to INTEGER NOT NULL,
    uid INTEGER NOT NULL,
    pkg TEXT NOT NULL,
    op TEXT NOT NULL,
    fg INTEGER NOT NULL DEFAULT 0,
    bg INTEGER NOT NULL DEFAULT 0,
    fg_rejected INTEGER NOT NULL DEFAULT 0,
    bg_rejected INTEGER NOT NULL DEFAULT 0,
    duration INTEGER NOT NULL DEFAULT 0,
    UNIQUE(span_from, uid, pkg, op)
);
CREATE INDEX IF NOT EXISTS op_history_uid ON op_history(uid, span_from);
CREATE INDEX IF NOT EXISTS op_history_end ON op_history(span_to);

CREATE TABLE IF NOT EXISTS session (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    start_t INTEGER NOT NULL,
    end_t INTEGER
);

CREATE TABLE IF NOT EXISTS monitor_event (
    t INTEGER NOT NULL,
    state TEXT NOT NULL,
    reason TEXT NOT NULL,
    UNIQUE(t, state)
);

CREATE TABLE IF NOT EXISTS user_action (
    t INTEGER NOT NULL,
    uid INTEGER NOT NULL,
    pkg TEXT NOT NULL,
    action TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS user_action_pkg ON user_action(pkg, t);
CREATE INDEX IF NOT EXISTS user_action_time ON user_action(t);

CREATE TABLE IF NOT EXISTS package_event (
    t INTEGER NOT NULL,
    uid INTEGER NOT NULL,
    pkg TEXT NOT NULL,
    event TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS package_event_pkg ON package_event(pkg, t);
CREATE INDEX IF NOT EXISTS package_event_time ON package_event(t);

CREATE TABLE IF NOT EXISTS meta (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);
"#;
