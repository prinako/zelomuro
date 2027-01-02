// SPDX-License-Identifier: Apache-2.0
use std::collections::HashSet;
use std::fs::File;
use std::panic::catch_unwind;
use std::sync::{Mutex, OnceLock};

use jni::objects::{JByteArray, JClass, JString};
use jni::sys::{jboolean, jint, jlong, jstring, JNI_FALSE, JNI_TRUE};
use jni::JNIEnv;

use zelomuro_adb::{
    build_adb_message, encode_adb_pubkey, format_adb_pubkey_line, parse_adb_message, AdbCommand,
    PairingPacketHeader,
};
use zelomuro_analytics::{
    build_overview_report, export_zip, AccessRules, AnalyticsStore, AttentionRules, ExportRequest,
    ReportRange,
};
use zelomuro_net::{
    build_dns_refused_response, parse_dns_message, parse_dns_question_name, parse_ip_packet,
    TrackerMatcher,
};
use zelomuro_probe_engine::{
    parse_am_proc_start_line, parse_appops_discrete, parse_appops_history, parse_binder_calls,
    parse_media_projection_active, parse_network_packets, parse_proc_net,
};

static TRACKER_MATCHER: OnceLock<Mutex<TrackerMatcher>> = OnceLock::new();
static ANALYTICS_STORE: OnceLock<Mutex<AnalyticsStore>> = OnceLock::new();
static ACCESS_RULES: OnceLock<Mutex<AccessRules>> = OnceLock::new();
static ATTENTION_RULES: OnceLock<Mutex<AttentionRules>> = OnceLock::new();

fn tracker_matcher() -> &'static Mutex<TrackerMatcher> {
    TRACKER_MATCHER.get_or_init(|| Mutex::new(TrackerMatcher::new()))
}

fn analytics_store() -> &'static Mutex<Option<AnalyticsStore>> {
    static STORE: OnceLock<Mutex<Option<AnalyticsStore>>> = OnceLock::new();
    let _ = ANALYTICS_STORE;
    STORE.get_or_init(|| Mutex::new(None))
}

fn access_rules() -> &'static Mutex<AccessRules> {
    ACCESS_RULES.get_or_init(|| Mutex::new(AccessRules::default()))
}

fn attention_rules() -> &'static Mutex<AttentionRules> {
    ATTENTION_RULES.get_or_init(|| Mutex::new(AttentionRules::default()))
}

fn get_string(env: &mut JNIEnv, s: &JString) -> Option<String> {
    env.get_string(s).ok().map(|js| js.into())
}

fn to_jstring(env: &mut JNIEnv, val: Option<String>) -> jstring {
    match val {
        Some(s) => env
            .new_string(s)
            .map(|js| js.into_raw())
            .unwrap_or(std::ptr::null_mut()),
        None => std::ptr::null_mut(),
    }
}

fn to_jbytes<'a>(env: &mut JNIEnv<'a>, val: Option<Vec<u8>>) -> JByteArray<'a> {
    match val {
        Some(b) => env.byte_array_from_slice(&b).unwrap_or_else(|_| {
            env.new_byte_array(0).expect("alloc empty byte array")
        }),
        None => env.new_byte_array(0).expect("alloc empty byte array"),
    }
}

// ---------------------------------------------------------------------------
// Core / Health
// ---------------------------------------------------------------------------

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_nativeVersion(
    mut env: JNIEnv,
    _class: JClass,
) -> jstring {
    let out = catch_unwind(|| "0.1.0-rust".to_string()).ok();
    to_jstring(&mut env, out)
}

// ---------------------------------------------------------------------------
// zelomuro-net
// ---------------------------------------------------------------------------

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parseIpPacketJson(
    mut env: JNIEnv,
    _class: JClass,
    packet: JByteArray,
) -> jstring {
    let raw = env.convert_byte_array(&packet).unwrap_or_default();
    let res = catch_unwind(|| {
        parse_ip_packet(&raw).and_then(|p| serde_json::to_string(&p).ok())
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parseDnsQuestionName(
    mut env: JNIEnv,
    _class: JClass,
    dns_payload: JByteArray,
) -> jstring {
    let raw = env.convert_byte_array(&dns_payload).unwrap_or_default();
    let res = catch_unwind(|| parse_dns_question_name(&raw)).ok().flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parseDnsMessageJson(
    mut env: JNIEnv,
    _class: JClass,
    dns_payload: JByteArray,
) -> jstring {
    let raw = env.convert_byte_array(&dns_payload).unwrap_or_default();
    let res = catch_unwind(|| {
        parse_dns_message(&raw).and_then(|m| serde_json::to_string(&m).ok())
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_buildDnsRefused(
    mut env: JNIEnv,
    _class: JClass,
    dns_query: JByteArray,
) -> jni::sys::jbyteArray {
    let raw = env.convert_byte_array(&dns_query).unwrap_or_default();
    let res = catch_unwind(|| build_dns_refused_response(&raw)).ok().flatten();
    to_jbytes(&mut env, res).into_raw()
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_loadTrackerRulesJson(
    mut env: JNIEnv,
    _class: JClass,
    json: JString,
) -> jint {
    let Some(text) = get_string(&mut env, &json) else {
        return -1;
    };
    catch_unwind(|| {
        let Ok(mut guard) = tracker_matcher().lock() else {
            return -1;
        };
        guard.load_json(&text).map(|n| n as jint).unwrap_or(-1)
    })
    .unwrap_or(-1)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_matchTrackerDomainJson(
    mut env: JNIEnv,
    _class: JClass,
    domain: JString,
) -> jstring {
    let Some(text) = get_string(&mut env, &domain) else {
        return std::ptr::null_mut();
    };
    let res = catch_unwind(|| {
        let guard = tracker_matcher().lock().ok()?;
        guard
            .match_domain(&text)
            .and_then(|m| serde_json::to_string(&m).ok())
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

// ---------------------------------------------------------------------------
// zelomuro-probe-engine
// ---------------------------------------------------------------------------

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parseProcNetJson(
    mut env: JNIEnv,
    _class: JClass,
    table: JString,
    proto: JString,
) -> jstring {
    let Some(t) = get_string(&mut env, &table) else {
        return std::ptr::null_mut();
    };
    let Some(p) = get_string(&mut env, &proto) else {
        return std::ptr::null_mut();
    };
    let res = catch_unwind(|| {
        let entries = parse_proc_net(&t, &p);
        serde_json::to_string(&entries).ok()
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parsePerfettoBinderJson(
    mut env: JNIEnv,
    _class: JClass,
    trace_bytes: JByteArray,
    watermark_ns: jlong,
) -> jstring {
    let raw = env.convert_byte_array(&trace_bytes).unwrap_or_default();
    let res = catch_unwind(|| {
        let parsed = parse_binder_calls(&raw, watermark_ns, |_, _| None, |_, _| true);
        serde_json::to_string(&parsed).ok()
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parsePerfettoPacketsJson(
    mut env: JNIEnv,
    _class: JClass,
    trace_bytes: JByteArray,
    watermark_ns: jlong,
) -> jstring {
    let raw = env.convert_byte_array(&trace_bytes).unwrap_or_default();
    let res = catch_unwind(|| {
        let parsed = parse_network_packets(&raw, watermark_ns);
        serde_json::to_string(&parsed).ok()
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parseAppOpsDiscreteJson(
    mut env: JNIEnv,
    _class: JClass,
    dump: JString,
) -> jstring {
    let Some(text) = get_string(&mut env, &dump) else {
        return std::ptr::null_mut();
    };
    let res = catch_unwind(|| serde_json::to_string(&parse_appops_discrete(&text)).ok())
        .ok()
        .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parseAppOpsHistoryJson(
    mut env: JNIEnv,
    _class: JClass,
    dump: JString,
) -> jstring {
    let Some(text) = get_string(&mut env, &dump) else {
        return std::ptr::null_mut();
    };
    let res = catch_unwind(|| serde_json::to_string(&parse_appops_history(&text)).ok())
        .ok()
        .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parseMediaProjectionJson(
    mut env: JNIEnv,
    _class: JClass,
    dump: JString,
) -> jstring {
    let Some(text) = get_string(&mut env, &dump) else {
        return std::ptr::null_mut();
    };
    let res = catch_unwind(|| serde_json::to_string(&parse_media_projection_active(&text)).ok())
        .ok()
        .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_parseAmProcStartJson(
    mut env: JNIEnv,
    _class: JClass,
    line: JString,
) -> jstring {
    let Some(text) = get_string(&mut env, &line) else {
        return std::ptr::null_mut();
    };
    let res = catch_unwind(|| {
        parse_am_proc_start_line(&text).and_then(|e| serde_json::to_string(&e).ok())
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

// ---------------------------------------------------------------------------
// zelomuro-adb
// ---------------------------------------------------------------------------

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_encodeAdbPubKeyLine(
    mut env: JNIEnv,
    _class: JClass,
    modulus_be: JByteArray,
    exponent: jint,
    label: JString,
) -> jstring {
    let mod_bytes = env.convert_byte_array(&modulus_be).unwrap_or_default();
    let Some(lbl) = get_string(&mut env, &label) else {
        return std::ptr::null_mut();
    };
    let res = catch_unwind(|| {
        let _ = encode_adb_pubkey(&mod_bytes, exponent as u32).ok()?;
        format_adb_pubkey_line(&mod_bytes, exponent as u32, &lbl).ok()
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_buildAdbFrame(
    mut env: JNIEnv,
    _class: JClass,
    cmd: jint,
    arg0: jint,
    arg1: jint,
    data: JByteArray,
) -> jni::sys::jbyteArray {
    let payload = env.convert_byte_array(&data).unwrap_or_default();
    let res = catch_unwind(|| {
        let c = AdbCommand::from_u32(cmd as u32)?;
        Some(build_adb_message(c, arg0 as u32, arg1 as u32, &payload))
    })
    .ok()
    .flatten();
    to_jbytes(&mut env, res).into_raw()
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_validateAdbFrame(
    env: JNIEnv,
    _class: JClass,
    frame: JByteArray,
) -> jboolean {
    let raw = env.convert_byte_array(&frame).unwrap_or_default();
    let ok = catch_unwind(|| parse_adb_message(&raw, true).ok().flatten().is_some()).unwrap_or(false);
    if ok { JNI_TRUE } else { JNI_FALSE }
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_validatePairingHeader(
    env: JNIEnv,
    _class: JClass,
    header: JByteArray,
) -> jboolean {
    let raw = env.convert_byte_array(&header).unwrap_or_default();
    let ok = catch_unwind(|| PairingPacketHeader::decode(&raw).is_ok()).unwrap_or(false);
    if ok { JNI_TRUE } else { JNI_FALSE }
}

// ---------------------------------------------------------------------------
// zelomuro-analytics
// ---------------------------------------------------------------------------

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_analyticsOpenEncrypted(
    mut env: JNIEnv,
    _class: JClass,
    enc_path: JString,
    key_bytes: JByteArray,
) -> jboolean {
    let Some(path) = get_string(&mut env, &enc_path) else {
        return JNI_FALSE;
    };
    let key_vec = env.convert_byte_array(&key_bytes).unwrap_or_default();
    if key_vec.len() != 32 {
        return JNI_FALSE;
    }
    let mut key = [0u8; 32];
    key.copy_from_slice(&key_vec);

    let ok = catch_unwind(|| {
        let store = AnalyticsStore::load_encrypted(&path, key).ok()?;
        let mut guard = analytics_store().lock().ok()?;
        *guard = Some(store);
        Some(())
    })
    .ok()
    .flatten()
    .is_some();
    if ok { JNI_TRUE } else { JNI_FALSE }
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_analyticsSaveEncrypted(
    mut env: JNIEnv,
    _class: JClass,
    enc_path: JString,
    key_bytes: JByteArray,
) -> jboolean {
    let Some(path) = get_string(&mut env, &enc_path) else {
        return JNI_FALSE;
    };
    let key_vec = env.convert_byte_array(&key_bytes).unwrap_or_default();
    if key_vec.len() != 32 {
        return JNI_FALSE;
    }
    let mut key = [0u8; 32];
    key.copy_from_slice(&key_vec);

    let ok = catch_unwind(|| {
        let guard = analytics_store().lock().ok()?;
        let store = guard.as_ref()?;
        store.save_encrypted(&path, key).ok()
    })
    .ok()
    .flatten()
    .is_some();
    if ok { JNI_TRUE } else { JNI_FALSE }
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_analyticsLoadRules(
    mut env: JNIEnv,
    _class: JClass,
    access_rules_json: JString,
    attention_rules_json: JString,
) -> jboolean {
    let Some(acc_json) = get_string(&mut env, &access_rules_json) else {
        return JNI_FALSE;
    };
    let Some(att_json) = get_string(&mut env, &attention_rules_json) else {
        return JNI_FALSE;
    };
    let ok = catch_unwind(|| {
        let acc = AccessRules::from_json(&acc_json).ok()?;
        let att = AttentionRules::from_json(&att_json).ok()?;
        *access_rules().lock().ok()? = acc;
        *attention_rules().lock().ok()? = att;
        Some(())
    })
    .ok()
    .flatten()
    .is_some();
    if ok { JNI_TRUE } else { JNI_FALSE }
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_analyticsOverviewJson(
    mut env: JNIEnv,
    _class: JClass,
    range_id: jint,
    now_ms: jlong,
) -> jstring {
    let range = match range_id {
        0 => ReportRange::Session,
        1 => ReportRange::Today,
        2 => ReportRange::Week,
        _ => ReportRange::Month,
    };
    let res = catch_unwind(|| {
        let store_guard = analytics_store().lock().ok()?;
        let store = store_guard.as_ref()?;
        let acc = access_rules().lock().ok()?;
        let att = attention_rules().lock().ok()?;
        let report =
            build_overview_report(store, &acc, &att, range, now_ms, &HashSet::new()).ok()?;
        serde_json::to_string(&report).ok()
    })
    .ok()
    .flatten();
    to_jstring(&mut env, res)
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_analyticsWipe(
    mut env: JNIEnv,
    _class: JClass,
    enc_path: JString,
) -> jboolean {
    let Some(path) = get_string(&mut env, &enc_path) else {
        return JNI_FALSE;
    };
    let ok = catch_unwind(|| {
        if let Ok(mut guard) = analytics_store().lock() {
            *guard = Some(AnalyticsStore::open_in_memory().ok()?);
        }
        AnalyticsStore::wipe_file(&path).ok()
    })
    .ok()
    .flatten()
    .is_some();
    if ok { JNI_TRUE } else { JNI_FALSE }
}

#[no_mangle]
pub extern "system" fn Java_online_prinako_zelomuro_nativebridge_ZelomuroNative_analyticsExportZip(
    mut env: JNIEnv,
    _class: JClass,
    output_path: JString,
    from_ms: jlong,
    to_ms: jlong,
    filter_uid: jint,
) -> jint {
    let Some(path) = get_string(&mut env, &output_path) else {
        return -1;
    };
    catch_unwind(|| {
        let store_guard = analytics_store().lock().ok()?;
        let store = store_guard.as_ref()?;
        let file = File::create(&path).ok()?;
        let req = ExportRequest {
            from_ms,
            to_ms,
            filter_uid: if filter_uid >= 0 { Some(filter_uid) } else { None },
            profile_json: None,
        };
        export_zip(store, &req, file).ok().map(|n| n as jint)
    })
    .ok()
    .flatten()
    .unwrap_or(-1)
}
