//! What the app shows about a project folder: its git branch, how far it is from
//! upstream, and a small logo. Git is run by argv under a short timeout, so a missing,
//! slow or confused `git` leaves those fields null instead of holding anything up.

use crate::fs::{base64, fs_error, resolve};
use crate::wire_io::{RpcError, INVALID_PARAMS};
use serde_json::{json, Value};
use std::path::Path;
use std::process::Stdio;
use std::time::Duration;
use tokio::process::Command;

/// Where a project keeps a picture, best first: SVG before raster, web layouts and
/// monorepos before the rest, Android launcher icons last.
pub const LOGOS: &[&str] = &[
    "favicon.svg",
    "favicon.png",
    "favicon.webp",
    "public/favicon.svg",
    "public/favicon.png",
    "public/favicon.webp",
    "app/favicon.svg",
    "app/favicon.png",
    "app/icon.svg",
    "app/icon.png",
    "src/app/favicon.svg",
    "src/app/favicon.png",
    "src/app/icon.svg",
    "src/app/icon.png",
    "apps/web/app/icon.svg",
    "apps/web/app/icon.png",
    "apps/web/app/apple-icon.png",
    "apps/web/app/favicon.svg",
    "apps/web/app/favicon.png",
    "apps/web/public/favicon.svg",
    "apps/web/public/favicon.png",
    "apps/frontend/public/favicon.svg",
    "apps/frontend/public/favicon.png",
    "apps/client/public/favicon.svg",
    "apps/client/public/favicon.png",
    "packages/web/public/favicon.svg",
    "packages/web/public/favicon.png",
    "src/favicon.svg",
    "src/favicon.png",
    "assets/favicon.svg",
    "assets/favicon.png",
    "assets/icon.svg",
    "assets/icon.png",
    "static/favicon.svg",
    "static/favicon.png",
    "web/favicon.svg",
    "web/favicon.png",
    "client/public/favicon.svg",
    "client/public/favicon.png",
    "frontend/public/favicon.svg",
    "frontend/public/favicon.png",
    "public/icon.svg",
    "public/icon.png",
    "public/logo.svg",
    "public/logo.png",
    // Big PNGs before any ICO: an ICO is often 16 to 48 pixels, blurry once scaled up.
    "public/apple-touch-icon.png",
    "public/icons/apple-touch-icon.png",
    "public/icon-512.png",
    "public/icons/icon-512.png",
    "static/icons/icon-512.png",
    "apps/web/public/icons/icon-512.png",
    "public/apple-icon.png",
    "favicon.ico",
    "public/favicon.ico",
    "app/favicon.ico",
    "src/app/favicon.ico",
    "apps/web/app/favicon.ico",
    "apps/web/public/favicon.ico",
    "static/favicon.ico",
    "assets/favicon.ico",
    "web/favicon.ico",
    "app/web/favicon.png",
    "site/favicon.png",
    "docs/brand/icon.svg",
    "docs/brand/icon-512.png",
    "docs/logo.svg",
    "docs/logo.png",
    "assets/logo.png",
    "icon.png",
    "logo.png",
    ".github/logo.png",
    "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png",
    "app/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png",
];
/// A logo larger than this is not sent.
pub const MAX_LOGO: u64 = 64 * 1024;
/// One deadline around all the git calls of a request.
const GIT_TIMEOUT: Duration = Duration::from_millis(2500);

pub async fn info(path: &str, home: &Path) -> Result<Value, RpcError> {
    if path.contains('\0') {
        return Err(RpcError::new(
            INVALID_PARAMS,
            "path: must not contain a NUL",
        ));
    }
    // Blocking filesystem work stays off the single runtime thread.
    let (path, home) = (path.to_string(), home.to_path_buf());
    let (root, logo) = tokio::task::spawn_blocking(move || {
        let dir = resolve(&path, &home)?;
        let root = std::fs::canonicalize(&dir).map_err(|e| fs_error(&e, &dir))?;
        let logo = find_logo(&root);
        Ok::<_, RpcError>((root, logo))
    })
    .await
    .map_err(|e| RpcError::new(INVALID_PARAMS, format!("project.info: {e}")))??;
    let (branch, behind, ahead) = git_state(&root).await;
    let (logo_name, logo) = match logo {
        Some((name, bytes)) => (Some(name), Some(base64(&bytes))),
        None => (None, None),
    };
    Ok(json!({"branch": branch, "ahead": ahead, "behind": behind,
        "logo": logo, "logo_name": logo_name}))
}

async fn git_state(root: &Path) -> (Option<String>, Option<u64>, Option<u64>) {
    // One deadline for both git calls, so the answer never waits 2 x the timeout, but
    // each call has its own timeout: slow counts keep the branch already read.
    let deadline = tokio::time::Instant::now() + GIT_TIMEOUT;
    let timed = |args: &'static [&'static str]| {
        let run = git(root, args);
        async move { tokio::time::timeout_at(deadline, run).await.ok().flatten() }
    };
    // A detached checkout prints the literal "HEAD": it has no branch.
    let branch = timed(&["rev-parse", "--abbrev-ref", "HEAD"])
        .await
        .filter(|b| b != "HEAD");
    let counts = match branch {
        Some(_) => timed(&["rev-list", "--left-right", "--count", "@{upstream}...HEAD"]).await,
        None => None,
    };
    let (behind, ahead) = counts
        .and_then(|c| {
            let mut n = c.split_whitespace().map(|n| n.parse::<u64>().ok());
            Some((n.next()??, n.next()??))
        })
        .unzip();
    (branch, behind, ahead)
}

/// Trimmed stdout of a successful `git -C dir args`, else `None` (also when it is slow).
async fn git(dir: &Path, args: &[&str]) -> Option<String> {
    let run = Command::new("git")
        .arg("-C")
        .arg(dir)
        .args(args)
        .stdin(Stdio::null())
        .stderr(Stdio::null())
        .kill_on_drop(true)
        .output();
    let out = run.await.ok()?;
    if !out.status.success() {
        return None;
    }
    let text = String::from_utf8(out.stdout).ok()?.trim().to_string();
    (!text.is_empty()).then_some(text)
}

/// The first candidate that is a regular file within the cap and really inside `root`.
fn find_logo(root: &Path) -> Option<(String, Vec<u8>)> {
    LOGOS.iter().find_map(|name| {
        let real = std::fs::canonicalize(root.join(name)).ok()?;
        if !real.starts_with(root) {
            return None;
        }
        let meta = std::fs::metadata(&real).ok()?;
        if !meta.is_file() || meta.len() > MAX_LOGO {
            return None;
        }
        Some((name.to_string(), std::fs::read(&real).ok()?))
    })
}
