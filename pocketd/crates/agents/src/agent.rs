use crate::proc::Proc;
use crate::{Agent, AgentKind, Phase};
use hc::types::Terminal;

/// herdr-core label on terminals the phone started.
pub const STARTED_LABEL: &str = "pocketdevdesk";

/// The agent running in an hc terminal. A terminal that runs no agent is a plain shell
/// (kind `shell`), which is never waiting on the person; a finished one stays only when
/// the phone started it, so it can be seen ended and removed.
pub fn agent_from_terminal(t: &Terminal) -> Option<Agent> {
    let phone_shell = t.labels.get("pocket-kind").is_some_and(|k| k == "shell");
    if t.state == "finished" {
        // One the phone started that ended in an error (an Ovchar session whose
        // supervisor stopped) stays too, saying why, whatever ran in it.
        let failed = t.labels.contains_key(STARTED_LABEL)
            && t.status.as_ref().is_some_and(|s| s.state == "error");
        return (phone_shell || failed).then(|| shell(t, Phase::Done));
    }
    let status_app = t.status.as_ref().and_then(|s| s.app.as_deref());
    let kind = if phone_shell {
        // A shell the phone started may have an agent in front now; then it is that agent.
        kind_from_foreground(t).unwrap_or(AgentKind::Shell)
    } else {
        match status_app {
            Some(app) => kind_from_app(app),
            None => match kind_from_foreground(t) {
                Some(k) => k,
                // Started by the phone and not yet recognised: left out until it is, so a
                // chat opened right after launch never starts as a terminal.
                None if t.labels.contains_key(STARTED_LABEL) => return None,
                None if t.status.is_none() => return Some(shell(t, shell_phase(t))),
                None => AgentKind::Other,
            },
        }
    };
    if kind == AgentKind::Shell {
        return Some(shell(t, shell_phase(t)));
    }
    let phase = match t.status.as_ref().map(|s| s.state.as_str()) {
        Some("blocked") => Phase::NeedsYou,
        Some("working") => Phase::Working,
        Some("idle") => Phase::Idle,
        Some("done") => Phase::Done,
        Some("error") => Phase::Error,
        _ => Phase::Unknown,
    };
    Some(Agent {
        terminal: t.address.clone(),
        kind,
        title: title(t),
        cwd: agent_cwd(t),
        project_root: None,
        workspace: workspace(t),
        phase,
        phase_since_ms: t.status_ms.unwrap_or(t.created_ms),
        activity: t
            .status
            .as_ref()
            .and_then(|s| s.msg.clone())
            .filter(|m| !m.is_empty()),
        active_ms: None,
        ask: None,
        has_chat: matches!(
            kind,
            AgentKind::Claude | AgentKind::Codex | AgentKind::Agy | AgentKind::Opencode
        ),
        run_id: None,
        backend: None,
        place: t.labels.get("tmux-place").cloned(),
        capabilities: None,
        unavailable_reasons: Default::default(),
    })
}

/// The identity of the run a terminal shows: a shell is its terminal, an agent its
/// foreground process and its start, so a restart is a new run at the same address.
pub fn run_id(t: &Terminal, kind: AgentKind, proc: &Proc) -> Option<String> {
    match kind {
        AgentKind::Shell => Some(format!("t{}", t.created_ms)),
        _ => {
            let pid = t.foreground.as_ref()?.pid;
            let started_ms = proc.started_ms(pid)?;
            Some(format!("p{pid}-{started_ms}"))
        }
    }
}

/// Running a command when the foreground is not the shell itself.
fn shell_phase(t: &Terminal) -> Phase {
    let base = |s: &str| {
        s.trim_start_matches('-')
            .rsplit('/')
            .next()
            .unwrap_or("")
            .to_string()
    };
    match (t.argv.first(), t.foreground.as_ref()) {
        (Some(sh), Some(fg)) if !fg.name.is_empty() && base(sh) != base(&fg.name) => Phase::Working,
        _ => Phase::Idle,
    }
}

/// Where the agent works: its own process's folder, else the terminal's. A terminal started
/// as `sh -lc "cd -- <project> && claude"` stays in the folder it opened in, so its own
/// folder would put every such agent in one project. A shell keeps the terminal's: what runs
/// in front of it changes with each command.
fn agent_cwd(t: &Terminal) -> String {
    t.foreground
        .as_ref()
        .map(|f| f.cwd.as_str())
        .filter(|c| !c.is_empty())
        .unwrap_or(&t.cwd)
        .to_string()
}

/// herdr-app's workspace, from its `where` label (`workspace / tab`).
fn workspace(t: &Terminal) -> Option<String> {
    let w = t.labels.get("where")?;
    let name = w.rsplit_once(" / ").map_or(w.as_str(), |(ws, _)| ws).trim();
    (!name.is_empty()).then(|| name.to_string())
}

fn shell(t: &Terminal, phase: Phase) -> Agent {
    Agent {
        terminal: t.address.clone(),
        kind: AgentKind::Shell,
        title: title(t),
        cwd: t.cwd.clone(),
        project_root: None,
        workspace: workspace(t),
        phase,
        phase_since_ms: t.finished_ms.or(t.status_ms).unwrap_or(t.created_ms),
        // Only an ended one's: a running shell's status is not news.
        activity: (phase == Phase::Done)
            .then(|| t.status.as_ref()?.msg.clone())
            .flatten()
            .filter(|m| !m.is_empty()),
        active_ms: None,
        ask: None,
        has_chat: false,
        run_id: None,
        backend: None,
        place: t.labels.get("tmux-place").cloned(),
        capabilities: None,
        unavailable_reasons: Default::default(),
    }
}

fn kind_from_app(app: &str) -> AgentKind {
    match app {
        "claude-code" | "claude" => AgentKind::Claude,
        "codex" => AgentKind::Codex,
        "antigravity" | "agy" => AgentKind::Agy,
        "omp" => AgentKind::Omp,
        "opencode" => AgentKind::Opencode,
        "pi" => AgentKind::Pi,
        "gemini" => AgentKind::Gemini,
        _ => AgentKind::Other,
    }
}

/// An agent that reports no status is still recognised by what runs in the terminal.
fn kind_from_foreground(t: &Terminal) -> Option<AgentKind> {
    let fg = t.foreground.as_ref()?;
    let base = |s: &str| s.rsplit('/').next().unwrap_or(s).to_string();
    let candidates = [
        Some(base(&fg.name)),
        fg.argv.first().map(|a| base(a)),
        fg.argv.get(1).map(|a| base(a)),
    ];
    candidates
        .into_iter()
        .flatten()
        .find_map(|n| match n.as_str() {
            "claude" => Some(AgentKind::Claude),
            "codex" => Some(AgentKind::Codex),
            "agy" | "antigravity" => Some(AgentKind::Agy),
            "omp" => Some(AgentKind::Omp),
            "opencode" => Some(AgentKind::Opencode),
            "pi" => Some(AgentKind::Pi),
            "gemini" => Some(AgentKind::Gemini),
            _ => None,
        })
}

/// The name herdr-app shows: hc's own name or title, so both apps agree.
fn title(t: &Terminal) -> String {
    let non_empty = |s: &Option<String>| s.clone().filter(|v| !v.is_empty());
    non_empty(&t.name)
        .or_else(|| non_empty(&t.title))
        .or_else(|| t.status.as_ref().and_then(|s| non_empty(&s.title)))
        .unwrap_or_else(|| {
            t.cwd
                .rsplit('/')
                .find(|p| !p.is_empty())
                .unwrap_or("agent")
                .to_string()
        })
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::{json, Value};

    fn term(v: Value) -> Terminal {
        let mut base =
            json!({"address": "t1", "cwd": "/w/app", "created_ms": 1000, "state": "live"});
        base.as_object_mut()
            .unwrap()
            .extend(v.as_object().unwrap().clone());
        serde_json::from_value(base).unwrap()
    }

    fn fixture_terminals() -> Vec<Terminal> {
        let raw = include_str!("../../../../fixtures/hc/terminal-list.json");
        let v: Value = serde_json::from_str(raw).unwrap();
        serde_json::from_value(v["result"]["terminals"].clone()).unwrap()
    }

    #[test]
    fn the_name_matches_herdr_app_and_an_old_phone_rename_is_ignored() {
        let t = term(
            json!({"title": "Herdr local LLM testing", "labels": {"pocket-title": "Claude Codeg"}}),
        );
        assert_eq!(title(&t), "Herdr local LLM testing");
        let t = term(json!({"name": "t-name", "title": "x"}));
        assert_eq!(title(&t), "t-name");
        let t = term(json!({"title": ""}));
        assert_eq!(title(&t), "app");
    }

    #[test]
    fn the_workspace_comes_from_herdr_app_s_where_label() {
        let t = term(json!({"labels": {"where": "wsl-cleanup / 1"}}));
        assert_eq!(workspace(&t).as_deref(), Some("wsl-cleanup"));
        let t = term(json!({"labels": {"where": "my app / Marketing"}}));
        assert_eq!(workspace(&t).as_deref(), Some("my app"));
        assert_eq!(workspace(&term(json!({}))), None);
        let t = term(json!({"labels": {"where": " / 1"}}));
        assert_eq!(workspace(&t), None);
    }

    #[test]
    fn blocked_claude_is_needs_you() {
        let t = term(
            json!({"status": {"state": "blocked", "kind": "permission", "app": "claude-code", "msg": "Run ls?"}, "status_ms": 5000}),
        );
        let a = agent_from_terminal(&t).unwrap();
        assert_eq!(a.kind, AgentKind::Claude);
        assert_eq!(a.phase, Phase::NeedsYou);
        assert_eq!(a.phase_since_ms, 5000);
        assert_eq!(a.activity.as_deref(), Some("Run ls?"));
        assert!(a.ask.is_none());
    }

    #[test]
    fn no_status_is_unknown_not_idle() {
        let t = term(
            json!({"foreground": {"pid": 9, "name": "claude", "argv": ["claude"], "cwd": "/w/app"}}),
        );
        let a = agent_from_terminal(&t).unwrap();
        assert_eq!(a.phase, Phase::Unknown);
        assert_eq!(a.phase_since_ms, 1000, "falls back to created_ms");
    }

    #[test]
    fn a_plain_shell_is_a_shell_that_is_never_waiting_on_you() {
        let shells: Vec<_> = fixture_terminals()
            .into_iter()
            .filter(|t| {
                t.status.is_none() && t.foreground.as_ref().is_some_and(|f| f.name == "zsh")
            })
            .collect();
        assert!(!shells.is_empty(), "fixture must hold a plain shell");
        for t in shells {
            let a = agent_from_terminal(&t).unwrap();
            assert_eq!(a.kind, AgentKind::Shell);
            assert_eq!(a.phase, Phase::Idle);
            assert!(!a.has_chat && a.ask.is_none());
        }
    }

    #[test]
    fn a_shell_running_a_command_is_working_and_never_needs_you() {
        let t = term(
            json!({"argv": ["/bin/zsh"], "foreground": {"pid": 9, "name": "sleep", "argv": ["sleep", "9"], "cwd": "/w"}}),
        );
        assert_eq!(agent_from_terminal(&t).unwrap().phase, Phase::Working);
        // Even a status that says blocked cannot make a plain terminal ask for the person.
        let t = term(
            json!({"status": {"state": "blocked", "app": "somebody"}, "labels": {"pocket-kind": "shell"}}),
        );
        assert_ne!(agent_from_terminal(&t).unwrap().phase, Phase::NeedsYou);
    }

    #[test]
    fn a_phone_shell_running_claude_is_claude() {
        let t = term(
            json!({"labels": {"pocket-kind": "shell"}, "foreground": {"pid": 9, "name": "claude", "argv": ["claude"], "cwd": "/w"}}),
        );
        assert_eq!(agent_from_terminal(&t).unwrap().kind, AgentKind::Claude);
    }

    #[test]
    fn a_finished_shell_the_phone_started_is_ended_and_others_are_gone() {
        let mine = term(json!({"state": "finished", "labels": {"pocket-kind": "shell"}}));
        let a = agent_from_terminal(&mine).unwrap();
        assert_eq!((a.kind, a.phase), (AgentKind::Shell, Phase::Done));
        let other = term(json!({"state": "finished"}));
        assert!(agent_from_terminal(&other).is_none());
    }

    #[test]
    fn a_session_the_phone_started_that_failed_stays_with_its_reason() {
        let lost = term(
            json!({"state": "finished", "labels": {"pocketdevdesk": "1"},
            "status": {"state": "error", "msg": "its state was lost"}}),
        );
        let a = agent_from_terminal(&lost).unwrap();
        assert_eq!(a.phase, Phase::Done);
        assert_eq!(a.activity.as_deref(), Some("its state was lost"));
        // Not the phone's: still gone.
        let theirs = term(json!({"state": "finished",
            "status": {"state": "error", "msg": "boom"}}));
        assert!(agent_from_terminal(&theirs).is_none());
        // A running shell's status is no activity line.
        let running = term(json!({"labels": {"pocket-kind": "shell"},
            "status": {"state": "error", "msg": "x"}}));
        assert_eq!(agent_from_terminal(&running).unwrap().activity, None);
    }

    #[test]
    fn an_agent_works_in_its_own_folder_not_the_one_its_terminal_opened_in() {
        let resumed = |dir: &str| {
            agent_from_terminal(&term(json!({
                "cwd": "/home/me",
                "status": {"app": "claude-code", "state": "idle"},
                "foreground": {"pid": 9, "name": "sh",
                    "argv": ["sh", "-lc", format!("cd -- '{dir}' && claude --resume x")], "cwd": dir}
            })))
            .unwrap()
            .cwd
        };
        assert_eq!(resumed("/home/me/a"), "/home/me/a");
        assert_eq!(resumed("/home/me/b"), "/home/me/b", "two projects stay two");
        let no_fg = term(json!({"status": {"app": "codex", "state": "idle"}}));
        assert_eq!(agent_from_terminal(&no_fg).unwrap().cwd, "/w/app");
        let shell = term(json!({"argv": ["/bin/zsh"],
            "foreground": {"pid": 9, "name": "sleep", "argv": ["sleep", "9"], "cwd": "/w"}}));
        assert_eq!(
            agent_from_terminal(&shell).unwrap().cwd,
            "/w/app",
            "a shell keeps its own"
        );
    }

    #[test]
    fn kind_falls_back_to_foreground_argv() {
        let t = term(
            json!({"foreground": {"pid": 9, "name": "node", "argv": ["node", "/usr/lib/codex"], "cwd": "/w"}}),
        );
        assert_eq!(agent_from_terminal(&t).unwrap().kind, AgentKind::Codex);
    }

    #[test]
    fn status_app_names_map_to_kinds() {
        for (app, kind) in [
            ("claude-code", AgentKind::Claude),
            ("codex", AgentKind::Codex),
            ("antigravity", AgentKind::Agy),
            ("omp", AgentKind::Omp),
            ("something-new", AgentKind::Other),
        ] {
            let t = term(json!({"status": {"state": "idle", "app": app}}));
            assert_eq!(agent_from_terminal(&t).unwrap().kind, kind, "{app}");
        }
    }

    #[test]
    fn title_prefers_name_then_title_then_cwd_basename() {
        let s = json!({"state": "idle", "app": "codex", "title": "status title"});
        let a = agent_from_terminal(&term(
            json!({"name": "my-name", "title": "term title", "status": s}),
        ))
        .unwrap();
        assert_eq!(a.title, "my-name");
        let a = agent_from_terminal(&term(json!({"title": "term title", "status": s}))).unwrap();
        assert_eq!(a.title, "term title");
        let a = agent_from_terminal(&term(json!({"title": "", "status": s}))).unwrap();
        assert_eq!(a.title, "status title");
        let a = agent_from_terminal(&term(json!({"status": {"state": "idle", "app": "codex"}})))
            .unwrap();
        assert_eq!(a.title, "app");
    }

    #[test]
    fn claude_codex_and_agy_have_chat() {
        for (app, chat) in [
            ("claude-code", true),
            ("codex", true),
            ("antigravity", true),
            ("omp", false),
        ] {
            let t = term(json!({"status": {"state": "idle", "app": app}}));
            assert_eq!(agent_from_terminal(&t).unwrap().has_chat, chat, "{app}");
        }
    }

    #[test]
    fn finished_terminal_is_not_an_agent() {
        let t = term(json!({"state": "finished", "status": {"state": "done", "app": "codex"}}));
        assert!(agent_from_terminal(&t).is_none());
    }

    /// A fake `/proc` in `dir`: boot at `btime` seconds, and `(pid, ticks after boot)`.
    fn fake_proc(dir: &std::path::Path, btime: u64, procs: &[(i32, u64)]) -> Proc {
        std::fs::write(dir.join("stat"), format!("cpu 0\nbtime {btime}\n")).unwrap();
        for (pid, ticks) in procs {
            let mut rest = vec!["0".to_string(); 30];
            rest[0] = "S".into();
            rest[19] = ticks.to_string();
            std::fs::create_dir_all(dir.join(pid.to_string())).unwrap();
            std::fs::write(
                dir.join(pid.to_string()).join("stat"),
                format!("{pid} (claude code) {}", rest.join(" ")),
            )
            .unwrap();
        }
        Proc::at(dir)
    }

    #[test]
    fn an_agents_run_is_its_process_and_its_start() {
        let dir = tempfile::tempdir().unwrap();
        let proc = fake_proc(dir.path(), 1_796_812_400, &[(9, 360_250), (10, 500)]);
        let t = term(
            json!({"foreground": {"pid": 9, "name": "claude", "argv": ["claude"], "cwd": "/w"}}),
        );
        assert_eq!(
            run_id(&t, AgentKind::Claude, &proc).as_deref(),
            Some("p9-1796816002500")
        );
        // Another process at the same address is another run.
        let t = term(
            json!({"foreground": {"pid": 10, "name": "claude", "argv": ["claude"], "cwd": "/w"}}),
        );
        assert_eq!(
            run_id(&t, AgentKind::Claude, &proc).as_deref(),
            Some("p10-1796812405000")
        );
    }

    #[test]
    fn a_run_is_unknown_without_a_foreground_or_a_start_time() {
        let dir = tempfile::tempdir().unwrap();
        let proc = fake_proc(dir.path(), 1_796_812_400, &[]);
        let no_stat = term(
            json!({"foreground": {"pid": 9, "name": "codex", "argv": ["codex"], "cwd": "/w"}}),
        );
        assert_eq!(run_id(&no_stat, AgentKind::Codex, &proc), None);
        assert_eq!(run_id(&term(json!({})), AgentKind::Codex, &proc), None);
        let no_proc = Proc::at(&dir.path().join("missing"));
        assert_eq!(run_id(&no_stat, AgentKind::Codex, &no_proc), None);
    }

    #[test]
    fn a_shells_run_is_its_terminal_whatever_it_runs() {
        let dir = tempfile::tempdir().unwrap();
        let proc = fake_proc(dir.path(), 1_796_812_400, &[(9, 100), (10, 200)]);
        let idle =
            term(json!({"foreground": {"pid": 9, "name": "zsh", "argv": ["zsh"], "cwd": "/w"}}));
        let busy = term(
            json!({"foreground": {"pid": 10, "name": "sleep", "argv": ["sleep", "9"], "cwd": "/w"}}),
        );
        assert_eq!(
            run_id(&idle, AgentKind::Shell, &proc).as_deref(),
            Some("t1000")
        );
        assert_eq!(
            run_id(&busy, AgentKind::Shell, &proc).as_deref(),
            Some("t1000")
        );
        // No /proc at all: a shell still has its run.
        let no_proc = Proc::at(&dir.path().join("missing"));
        assert_eq!(
            run_id(&idle, AgentKind::Shell, &no_proc).as_deref(),
            Some("t1000")
        );
    }

    #[test]
    fn a_just_started_pocket_agent_is_not_a_shell() {
        // Launched by the phone, not yet reporting a status or a recognised foreground.
        let t = term(json!({"labels": {"pocketdevdesk": "1"},
            "foreground": {"pid": 9, "name": "zsh", "argv": ["zsh", "-lic"], "cwd": "/w"}}));
        let a = agent_from_terminal(&t);
        assert!(a.is_none_or(|a| a.kind != AgentKind::Shell));
        // The phone's own shell is still a shell.
        let s = term(json!({"labels": {"pocketdevdesk": "1", "pocket-kind": "shell"}}));
        assert_eq!(agent_from_terminal(&s).unwrap().kind, AgentKind::Shell);
    }
}
