// SPDX-License-Identifier: Apache-2.0
use std::fs::{self, File, OpenOptions};
use std::io::{self, BufRead, BufReader, Seek, SeekFrom, Write};
use std::path::{Path, PathBuf};

const DEFAULT_SEGMENT_BYTES: u64 = 8 * 1024 * 1024;
const DEFAULT_MAX_BYTES: u64 = 256 * 1024 * 1024;

/// Crash-safe append-only JSONL disk spool (`events-<firstSeq>.jsonl`).
/// Supports sequence-based reading and ack-driven segment deletion.
pub struct EventSpool {
    dir: PathBuf,
    next_seq: u64,
    segment_limit: u64,
    max_bytes: u64,
}

impl EventSpool {
    pub fn open(dir: impl AsRef<Path>) -> io::Result<Self> {
        let dir = dir.as_ref().to_path_buf();
        fs::create_dir_all(&dir)?;
        let mut spool = Self {
            dir,
            next_seq: 1,
            segment_limit: DEFAULT_SEGMENT_BYTES,
            max_bytes: DEFAULT_MAX_BYTES,
        };
        spool.recover_next_seq()?;
        Ok(spool)
    }

    pub fn with_limits(mut self, segment_limit: u64, max_bytes: u64) -> Self {
        self.segment_limit = segment_limit.max(1024);
        self.max_bytes = max_bytes.max(self.segment_limit);
        self
    }

    fn recover_next_seq(&mut self) -> io::Result<()> {
        let segments = self.list_segments()?;
        if let Some((_, last_path)) = segments.last() {
            let file = File::open(last_path)?;
            let reader = BufReader::new(file);
            for line in reader.lines().map_while(Result::ok) {
                if let Some(seq) = extract_seq(&line) {
                    if seq >= self.next_seq {
                        self.next_seq = seq + 1;
                    }
                }
            }
        }
        Ok(())
    }

    fn list_segments(&self) -> io::Result<Vec<(u64, PathBuf)>> {
        let mut out = Vec::new();
        for entry in fs::read_dir(&self.dir)? {
            let entry = entry?;
            let name = entry.file_name();
            let Some(name_str) = name.to_str() else {
                continue;
            };
            if let Some(num) = name_str
                .strip_prefix("events-")
                .and_then(|s| s.strip_suffix(".jsonl"))
            {
                if let Ok(first_seq) = num.parse::<u64>() {
                    out.push((first_seq, entry.path()));
                }
            }
        }
        out.sort_by_key(|(s, _)| *s);
        Ok(out)
    }

    pub fn append(&mut self, json_payload: &str) -> io::Result<u64> {
        let seq = self.next_seq;
        let line = if let Some(rest) = json_payload.trim().strip_prefix('{') {
            format!("{{\"seq\":{seq},{rest}\n")
        } else {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "spool payload must be a JSON object",
            ));
        };

        let mut segments = self.list_segments()?;
        let target_path = match segments.last() {
            Some((_, path)) => {
                let len = fs::metadata(path).map(|m| m.len()).unwrap_or(0);
                if len + line.len() as u64 <= self.segment_limit {
                    path.clone()
                } else {
                    self.dir.join(format!("events-{seq}.jsonl"))
                }
            }
            None => self.dir.join(format!("events-{seq}.jsonl")),
        };

        let mut file = OpenOptions::new()
            .create(true)
            .append(true)
            .open(&target_path)?;
        file.write_all(line.as_bytes())?;
        file.flush()?;
        self.next_seq = seq + 1;

        // Enforce disk cap by dropping oldest segments.
        segments = self.list_segments()?;
        let mut total: u64 = segments
            .iter()
            .map(|(_, p)| fs::metadata(p).map(|m| m.len()).unwrap_or(0))
            .sum();
        for (_, path) in segments {
            if total <= self.max_bytes {
                break;
            }
            if path == target_path {
                break;
            }
            let sz = fs::metadata(&path).map(|m| m.len()).unwrap_or(0);
            if fs::remove_file(&path).is_ok() {
                total = total.saturating_sub(sz);
            }
        }
        Ok(seq)
    }

    pub fn read_after(&self, after_seq: u64, limit: usize) -> io::Result<Vec<String>> {
        let mut results = Vec::new();
        for (_, path) in self.list_segments()? {
            if results.len() >= limit {
                break;
            }
            let mut file = File::open(path)?;
            let _ = file.seek(SeekFrom::Start(0));
            let reader = BufReader::new(file);
            for line in reader.lines().map_while(Result::ok) {
                if let Some(seq) = extract_seq(&line) {
                    if seq > after_seq {
                        results.push(line);
                        if results.len() >= limit {
                            break;
                        }
                    }
                }
            }
        }
        Ok(results)
    }

    /// Removes all segments whose events are guaranteed `<= ack_seq`.
    pub fn ack_through(&self, ack_seq: u64) -> io::Result<usize> {
        let segments = self.list_segments()?;
        let mut removed = 0usize;
        for pair in segments.windows(2) {
            let (_, ref path) = pair[0];
            let (next_first, _) = pair[1];
            if next_first <= ack_seq && fs::remove_file(path).is_ok() {
                removed += 1;
            }
        }
        Ok(removed)
    }
}

fn extract_seq(line: &str) -> Option<u64> {
    let idx = line.find("\"seq\":")?;
    let rest = &line[idx + 6..];
    let end = rest
        .find(|c: char| !c.is_ascii_digit())
        .unwrap_or(rest.len());
    rest[..end].parse::<u64>().ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn appends_rotates_reads_and_acks() {
        let tmp = std::env::temp_dir().join(format!("zelomuro_spool_test_{}", std::process::id()));
        let _ = fs::remove_dir_all(&tmp);
        let mut spool = EventSpool::open(&tmp).unwrap().with_limits(1024, 4096);
        let payload = format!("{{\"kind\":\"access\",\"pad\":\"{}\"}}", "x".repeat(400));
        for _ in 0..5 {
            spool.append(&payload).unwrap();
        }
        let batch = spool.read_after(2, 10).unwrap();
        assert_eq!(batch.len(), 3);
        let removed = spool.ack_through(5).unwrap();
        assert!(removed >= 1);
        let _ = fs::remove_dir_all(&tmp);
    }
}
