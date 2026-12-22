//! `project.info`: a folder's git branch, distance from upstream and logo, never holding up the link.

mod common;

use common::*;
use serde_json::{json, Value};
use std::fs;
use std::path::Path;
use std::process::Command;

fn git(dir: &Path, args: &[&str]) {
    let out = Command::new("git")
        .arg("-C")
        .arg(dir)
        .args(["-c", "user.name=t", "-c", "user.email=t@example.invalid"])
        .args(args)
        .output()
        .unwrap();
    assert!(out.status.success(), "git {args:?}: {out:?}");
}

fn phone(dir: &Path) -> (FakeHc, Phone) {
    let hc = FakeHc::start(dir, vec![]);
    let mut phone = Phone::start(dir, &hc.path);
    phone.hello();
    (hc, phone)
}

fn unbase64(s: &str) -> Vec<u8> {
    let alpha = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = Vec::new();
    let mut buf = 0u32;
    let mut bits = 0;
    for c in s.bytes().filter(|&c| c != b'=') {
        buf = buf << 6 | alpha.iter().position(|&a| a == c).unwrap() as u32;
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push((buf >> bits) as u8);
        }
    }
    out
}

#[test]
fn a_repo_reports_its_branch_and_how_far_it_is_from_upstream() {
    let dir = tempfile::tempdir().unwrap();
    let bare = dir.path().join("up.git");
    let work = dir.path().join("work");
    fs::create_dir_all(&bare).unwrap();
    git(&bare, &["init", "--bare", "-b", "main"]);
    fs::create_dir_all(&work).unwrap();
    git(&work, &["init", "-b", "main"]);
    git(&work, &["commit", "--allow-empty", "-m", "one"]);
    git(&work, &["remote", "add", "origin", bare.to_str().unwrap()]);
    git(&work, &["push", "-u", "origin", "main"]);
    git(&work, &["commit", "--allow-empty", "-m", "two"]);
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": work}));
    assert_eq!(r["result"]["branch"], "main", "{r}");
    assert_eq!(r["result"]["ahead"], 1);
    assert_eq!(r["result"]["behind"], 0);
}

#[test]
fn a_folder_that_is_not_a_repo_has_no_branch() {
    let dir = tempfile::tempdir().unwrap();
    let plain = dir.path().join("plain");
    fs::create_dir_all(&plain).unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": plain}));
    assert_eq!(r["result"]["branch"], Value::Null, "{r}");
    assert_eq!(r["result"]["ahead"], Value::Null);
    assert_eq!(r["result"]["behind"], Value::Null);
    assert_eq!(r["result"]["logo"], Value::Null);
}

#[test]
fn no_upstream_means_no_counts() {
    let dir = tempfile::tempdir().unwrap();
    let work = dir.path().join("work");
    fs::create_dir_all(&work).unwrap();
    git(&work, &["init", "-b", "main"]);
    git(&work, &["commit", "--allow-empty", "-m", "one"]);
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": work}));
    assert_eq!(r["result"]["branch"], "main", "{r}");
    assert_eq!(r["result"]["ahead"], Value::Null);
    assert_eq!(r["result"]["behind"], Value::Null);
}

#[test]
fn the_first_logo_found_is_sent() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path().join("p");
    fs::create_dir_all(p.join("public")).unwrap();
    fs::write(p.join("public/favicon.png"), b"\x89PNGfav").unwrap();
    fs::write(p.join("logo.png"), b"other").unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": p}));
    assert_eq!(r["result"]["logo_name"], "public/favicon.png", "{r}");
    assert_eq!(
        unbase64(r["result"]["logo"].as_str().unwrap()),
        b"\x89PNGfav"
    );
}

#[test]
fn the_logo_search_prefers_svg_and_finds_monorepo_layouts() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path().join("p");
    fs::create_dir_all(p.join("apps/web/public")).unwrap();
    fs::create_dir_all(p.join("public")).unwrap();
    fs::write(p.join("apps/web/public/favicon.svg"), b"<svg/>").unwrap();
    fs::write(p.join("public/favicon.ico"), b"ico").unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": p}));
    assert_eq!(
        r["result"]["logo_name"], "apps/web/public/favicon.svg",
        "{r}"
    );
    assert_eq!(unbase64(r["result"]["logo"].as_str().unwrap()), b"<svg/>");
}

#[test]
fn a_big_png_beats_a_favicon_ico() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path().join("p");
    fs::create_dir_all(p.join("public")).unwrap();
    fs::write(p.join("public/favicon.ico"), b"ico").unwrap();
    fs::write(p.join("public/icon-512.png"), b"\x89PNGbig").unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": p}));
    assert_eq!(r["result"]["logo_name"], "public/icon-512.png", "{r}");
}

#[test]
fn android_launcher_icons_are_found() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path().join("p");
    let rel = "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png";
    fs::create_dir_all(p.join(rel).parent().unwrap()).unwrap();
    fs::write(p.join(rel), b"\x89PNGlauncher").unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": p}));
    assert_eq!(r["result"]["logo_name"], rel, "{r}");
}

#[test]
fn a_too_big_logo_is_skipped_for_the_next() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path().join("p");
    fs::create_dir_all(&p).unwrap();
    fs::write(p.join("favicon.svg"), vec![b' '; 64 * 1024 + 1]).unwrap();
    fs::write(p.join("favicon.png"), vec![0u8; 64 * 1024 + 1]).unwrap();
    fs::write(p.join("logo.png"), b"small").unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": p}));
    assert_eq!(r["result"]["logo_name"], "logo.png", "{r}");
    fs::remove_file(p.join("logo.png")).unwrap();
    let r = phone.call("project.info", json!({"path": p}));
    assert_eq!(r["result"]["logo"], Value::Null, "{r}");
    assert_eq!(r["result"]["logo_name"], Value::Null);
}

#[test]
fn a_logo_that_links_outside_the_folder_is_not_sent() {
    let dir = tempfile::tempdir().unwrap();
    let p = dir.path().join("p");
    fs::create_dir_all(&p).unwrap();
    fs::write(dir.path().join("secret.png"), b"secret").unwrap();
    std::os::unix::fs::symlink(dir.path().join("secret.png"), p.join("logo.png")).unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": p}));
    assert_eq!(r["result"]["logo"], Value::Null, "{r}");
}

#[test]
fn a_relative_or_missing_path_is_refused() {
    let dir = tempfile::tempdir().unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": "rel/x"}));
    assert_eq!(r["error"]["code"], -32602, "{r}");
    let r = phone.call("project.info", json!({"path": "/nope-pocket-test"}));
    assert_eq!(r["error"]["code"], -32060, "{r}");
    assert_eq!(r["error"]["data"]["kind"], "not_found");
}

#[test]
fn a_slow_git_does_not_hold_up_other_requests() {
    let dir = tempfile::tempdir().unwrap();
    let bin = dir.path().join("bin");
    fs::create_dir_all(&bin).unwrap();
    let fake = bin.join("git");
    fs::write(&fake, "#!/bin/sh\nexec sleep 10\n").unwrap();
    use std::os::unix::fs::PermissionsExt;
    fs::set_permissions(&fake, fs::Permissions::from_mode(0o755)).unwrap();
    let path = format!("{}:{}", bin.display(), std::env::var("PATH").unwrap());
    let p = dir.path().join("p");
    fs::create_dir_all(&p).unwrap();
    let hc = FakeHc::start(dir.path(), vec![]);
    let mut phone = Phone::start_with(dir.path(), &hc.path, &[("PATH", &path)]);
    let info = phone.send("project.info", json!({"path": p}));
    let hello = phone.send("hello", json!({"app_version": VERSION}));
    let first = phone.next_message();
    assert_eq!(first["id"], json!(hello), "hello answers first: {first}");
    let second = phone.next_message();
    assert_eq!(second["id"], json!(info), "{second}");
    assert_eq!(second["result"]["branch"], Value::Null);
    assert_eq!(second["result"]["ahead"], Value::Null);
}

#[test]
fn slow_counts_keep_the_branch() {
    let dir = tempfile::tempdir().unwrap();
    let bin = dir.path().join("bin");
    fs::create_dir_all(&bin).unwrap();
    let fake = bin.join("git");
    // Answers the branch at once; the counts never come back within the deadline.
    fs::write(
        &fake,
        "#!/bin/sh\ncase \"$*\" in *rev-parse*) echo main;; *) exec sleep 10;; esac\n",
    )
    .unwrap();
    use std::os::unix::fs::PermissionsExt;
    fs::set_permissions(&fake, fs::Permissions::from_mode(0o755)).unwrap();
    let path = format!("{}:{}", bin.display(), std::env::var("PATH").unwrap());
    let p = dir.path().join("p");
    fs::create_dir_all(&p).unwrap();
    let hc = FakeHc::start(dir.path(), vec![]);
    let mut phone = Phone::start_with(dir.path(), &hc.path, &[("PATH", &path)]);
    phone.hello();
    let r = phone.call("project.info", json!({"path": p}));
    assert_eq!(r["result"]["branch"], "main", "{r}");
    assert_eq!(r["result"]["ahead"], Value::Null);
    assert_eq!(r["result"]["behind"], Value::Null);
}

#[test]
fn a_detached_head_has_no_branch() {
    let dir = tempfile::tempdir().unwrap();
    let work = dir.path().join("work");
    fs::create_dir_all(&work).unwrap();
    git(&work, &["init", "-b", "main"]);
    git(&work, &["commit", "--allow-empty", "-m", "one"]);
    git(&work, &["checkout", "--detach", "HEAD"]);
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": work}));
    assert_eq!(r["result"]["branch"], Value::Null, "{r}");
    assert_eq!(r["result"]["ahead"], Value::Null);
}

#[test]
fn a_path_with_a_nul_is_refused() {
    let dir = tempfile::tempdir().unwrap();
    let (_hc, mut phone) = phone(dir.path());
    let r = phone.call("project.info", json!({"path": "/tmp/a\u{0}b"}));
    assert_eq!(r["error"]["code"], -32602, "{r}");
}
