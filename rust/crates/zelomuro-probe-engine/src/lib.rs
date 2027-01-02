// SPDX-License-Identifier: Apache-2.0
pub mod dumpsys;
pub mod event_log;
pub mod perfetto;
pub mod proc_net;
pub mod spool;

pub use dumpsys::{
    parse_appops_discrete, parse_appops_history, parse_media_projection_active,
    DiscreteOpEvent, HistoricalOpCount,
};
pub use event_log::{parse_am_proc_start_line, ProcStartEvent};
pub use perfetto::{
    parse_binder_calls, parse_network_packets, BinderCall, BinderCallsResult, FlowKey,
    NetworkFlowBytes, NetworkPacketsResult,
};
pub use proc_net::{parse_proc_net, ConnectionAggregator, ConnectionRecord, SocketEntry};
pub use spool::EventSpool;
