// SPDX-License-Identifier: Apache-2.0
use std::ffi::CString;
use std::io::Write;

use crate::{is_safe_dirname, LaunchArgs};

const SHELL_ID: u32 = 2000;
const INET_GROUP: u32 = 3003;
const MAX_SHELL_GROUPS: usize = 1024;
const SHELL_SELINUX_CONTEXT: &[u8] = b"u:r:shell:s0";

// Android ADB shell supplementary groups, including inet (3003).
const SHELL_GROUPS: &[libc::gid_t] = &[
    1004, 1007, 1011, 1015, 1028, 1078, 1079, 3001, 3002, INET_GROUP, 3006, 3009, 3011, 3012,
];

#[cfg(target_os = "android")]
const LINUX_CAPABILITY_VERSION_3: u32 = 0x2008_0522;
#[cfg(target_os = "android")]
const LINUX_CAPABILITY_U32S_3: usize = 2;

#[cfg(target_os = "android")]
#[repr(C)]
struct CapHeader {
    version: u32,
    pid: i32,
}

#[cfg(target_os = "android")]
#[repr(C)]
#[derive(Default, Clone, Copy)]
struct CapData {
    effective: u32,
    permitted: u32,
    inheritable: u32,
}

#[cfg(target_os = "android")]
fn clear_caps_if_any() -> bool {
    let mut header = CapHeader {
        version: LINUX_CAPABILITY_VERSION_3,
        pid: 0,
    };
    let mut current = [CapData::default(); LINUX_CAPABILITY_U32S_3];
    let rc = unsafe { libc::syscall(libc::SYS_capget, &mut header as *mut _, current.as_mut_ptr()) };
    let has_caps = if rc == 0 {
        current
            .iter()
            .any(|c| c.effective != 0 || c.permitted != 0 || c.inheritable != 0)
    } else {
        true
    };
    if !has_caps {
        return true;
    }
    let empty = [CapData::default(); LINUX_CAPABILITY_U32S_3];
    let rc = unsafe { libc::syscall(libc::SYS_capset, &mut header as *mut _, empty.as_ptr()) };
    rc == 0
}

#[cfg(not(target_os = "android"))]
fn clear_caps_if_any() -> bool {
    true
}

fn prepare_probe_dir_as_root(dirname: &str) -> bool {
    if !is_safe_dirname(dirname) {
        return false;
    }
    let Ok(base) = CString::new("/data/local/tmp") else {
        return false;
    };
    let Ok(dir_c) = CString::new(dirname) else {
        return false;
    };

    unsafe {
        let tmp_fd = libc::open(
            base.as_ptr(),
            libc::O_RDONLY | libc::O_DIRECTORY | libc::O_NOFOLLOW | libc::O_CLOEXEC,
        );
        if tmp_fd < 0 {
            return false;
        }
        let mk = libc::mkdirat(tmp_fd, dir_c.as_ptr(), 0o700);
        if mk != 0 && std::io::Error::last_os_error().raw_os_error() != Some(libc::EEXIST) {
            libc::close(tmp_fd);
            return false;
        }
        let dir_fd = libc::openat(
            tmp_fd,
            dir_c.as_ptr(),
            libc::O_RDONLY | libc::O_DIRECTORY | libc::O_NOFOLLOW | libc::O_CLOEXEC,
        );
        libc::close(tmp_fd);
        if dir_fd < 0 {
            return false;
        }

        let mut st: libc::stat = std::mem::zeroed();
        if libc::fstat(dir_fd, &mut st) != 0
            || (st.st_mode & libc::S_IFMT) != libc::S_IFDIR
            || (st.st_uid != 0 && st.st_uid != SHELL_ID)
        {
            libc::close(dir_fd);
            return false;
        }
        if libc::fchown(dir_fd, SHELL_ID, SHELL_ID) != 0 || libc::fchmod(dir_fd, 0o700) != 0 {
            libc::close(dir_fd);
            return false;
        }

        let dup_fd = libc::dup(dir_fd);
        if dup_fd >= 0 {
            let dir_ptr = libc::fdopendir(dup_fd);
            if dir_ptr.is_null() {
                libc::close(dup_fd);
            } else {
                loop {
                    let entry = libc::readdir(dir_ptr);
                    if entry.is_null() {
                        break;
                    }
                    let name = std::ffi::CStr::from_ptr((*entry).d_name.as_ptr());
                    let bytes = name.to_bytes();
                    if bytes == b"." || bytes == b".." {
                        continue;
                    }
                    let file_fd = libc::openat(
                        dir_fd,
                        name.as_ptr(),
                        libc::O_RDONLY | libc::O_NOFOLLOW | libc::O_NONBLOCK | libc::O_CLOEXEC,
                    );
                    if file_fd < 0 {
                        continue;
                    }
                    let mut fst: libc::stat = std::mem::zeroed();
                    if libc::fstat(file_fd, &mut fst) == 0
                        && (fst.st_mode & libc::S_IFMT) == libc::S_IFREG
                        && fst.st_uid == 0
                    {
                        let _ = libc::fchown(file_fd, SHELL_ID, SHELL_ID);
                    }
                    libc::close(file_fd);
                }
                libc::closedir(dir_ptr);
            }
        }
        libc::close(dir_fd);
    }
    true
}

fn drop_bounding_caps() {
    #[cfg(target_os = "linux")]
    let pr_read = libc::PR_CAPBSET_READ;
    #[cfg(target_os = "android")]
    let pr_read = libc::PR_CAPBSET_READ;

    #[cfg(any(target_os = "linux", target_os = "android"))]
    unsafe {
        let mut cap: libc::c_long = 0;
        while libc::prctl(pr_read, cap, 0, 0, 0) >= 0 {
            let _ = libc::prctl(libc::PR_CAPBSET_DROP, cap, 0, 0, 0);
            cap += 1;
        }
    }
}

fn request_shell_exec_context() {
    if let Ok(mut f) = std::fs::OpenOptions::new()
        .write(true)
        .open("/proc/self/attr/exec")
    {
        let _ = f.write_all(SHELL_SELINUX_CONTEXT);
    }
}

fn has_shell_groups() -> bool {
    unsafe {
        let count = libc::getgroups(0, std::ptr::null_mut());
        if count <= 0 || count as usize > MAX_SHELL_GROUPS {
            return false;
        }
        let mut groups = vec![0 as libc::gid_t; count as usize];
        let actual = libc::getgroups(count, groups.as_mut_ptr());
        if actual <= 0 {
            return false;
        }
        let mut has_inet = false;
        for &g in &groups[..actual as usize] {
            if g == 0 {
                return false;
            }
            if g == INET_GROUP {
                has_inet = true;
            }
        }
        has_inet
    }
}

fn has_shell_ids() -> bool {
    unsafe {
        let (mut ruid, mut euid, mut suid) = (u32::MAX, u32::MAX, u32::MAX);
        let (mut rgid, mut egid, mut sgid) = (u32::MAX, u32::MAX, u32::MAX);
        libc::getresuid(&mut ruid, &mut euid, &mut suid) == 0
            && libc::getresgid(&mut rgid, &mut egid, &mut sgid) == 0
            && ruid == SHELL_ID
            && euid == SHELL_ID
            && suid == SHELL_ID
            && rgid == SHELL_ID
            && egid == SHELL_ID
            && sgid == SHELL_ID
    }
}

pub fn run(args: &LaunchArgs) -> i32 {
    unsafe {
        if libc::geteuid() == 0 {
            if let Some(ref dir) = args.prepare_dir {
                if !prepare_probe_dir_as_root(dir) {
                    eprintln!("zelomuro shell: refused unsafe probe directory");
                    return 1;
                }
            }
            request_shell_exec_context();
            drop_bounding_caps();
            if libc::setgroups(SHELL_GROUPS.len() as _, SHELL_GROUPS.as_ptr()) != 0
                || libc::setresgid(SHELL_ID, SHELL_ID, SHELL_ID) != 0
                || libc::setresuid(SHELL_ID, SHELL_ID, SHELL_ID) != 0
            {
                eprintln!("zelomuro shell: switch identity failed");
                return 1;
            }
        }
    }

    if !has_shell_ids() || !has_shell_groups() {
        eprintln!("zelomuro shell: unexpected user or groups");
        return 1;
    }

    if !clear_caps_if_any() {
        eprintln!("zelomuro shell: drop privileges failed");
        return 1;
    }

    let Ok(sh) = CString::new("/system/bin/sh") else {
        return 1;
    };
    let Ok(arg0) = CString::new("sh") else {
        return 1;
    };
    let Ok(arg1) = CString::new("-c") else {
        return 1;
    };
    let Ok(cmd) = CString::new(args.command.as_str()) else {
        return 1;
    };

    unsafe {
        libc::execl(
            sh.as_ptr(),
            arg0.as_ptr(),
            arg1.as_ptr(),
            cmd.as_ptr(),
            std::ptr::null::<libc::c_char>(),
        );
    }
    eprintln!("zelomuro shell: start shell failed");
    1
}
