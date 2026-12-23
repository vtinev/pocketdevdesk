# PocketDevDesk: design

Status: draft for approval, 2026-12-09.
Name: **PocketDevDesk** (app), **pocketd** (machine-side companion).
Repo: a new public GitHub repo, `pocketdevdesk`, written from scratch.

## 1. Intent

A phone app for supervising coding agents that run under **herdr-core**
(`hc`) on the owner's machines. It shows every agent on every machine, says
the moment one needs the person, lets them answer safely in seconds, and shows
each agent's work as a native chat. It is built only for herdr-core, which
already provides terminals, files, remote exec, events, documents and
multi-machine reach (`terminal.*`, `file.*`, `machine.exec`,
`events.subscribe`, `doc.*`, `machine.*`), so the app stays small and fast.

**Who it is for:** a supervisor, not a pair-programmer. Their agents work on
their machines while they are elsewhere, with seconds of attention, one hand
and a flaky radio. Every time they pick up the phone they ask, in order:

1. Does anything need me?
2. Is everything alive and on track?
3. What did it do?
4. Steer it: correct, redirect, stop, start.
5. Can I trust it, and what this app shows?

**Product principles** (go into the repo's `AGENTS.md`):

1. Attention is the product: what needs the person is the loudest thing on any
   screen, and the only loud thing. Nothing moves at rest.
2. Bring the action to the information: answer from the list, the chat or the
   notification's target. Outcome first, process one tap down, raw detail deeper.
3. Safe by construction: nothing is approved silently, by default or on a
   timeout. The person sees the command they approve. A tap for cheap, Undo
   for slips, a hold for risky or irreversible, a confirm sheet with live data
   for bulk.
4. Honest about what the phone knows: stale shows as stale, a cached screen
   never answers anything, offline says offline, a failure says what happened
   and what to do.
5. Instant: feedback on pointer-down; paint the last known state at once.
6. One of each: one toast, one sheet, one photo viewer, one guard.
7. Never a dead end, never a silent loss: unavailable things stay, dimmed,
   with their reason; typed text survives failures.
8. Respect the battery and the radio: every timer, poll and subscription stops
   when nobody looks.

**Feel:** like the new Claude mobile app (owner's screenshot): calm dark
surfaces, rounded cards, a pill composer, generous text, bottom tabs. Its own
colours, never Claude's.

## 2. Goals

1. **One home list of every agent on every machine**, sortable by Needs you
   (default), Projects, Machines. Answer approvals and questions from the card.
2. **A native chat for every agent herdr-core runs**: Claude Code, Codex, omp,
   Antigravity (agy), OpenCode, pi, Gemini, and any agent added later. One chat
   component for all.
3. **Works with herdr-core out of the box**: needs only sshd and `hc` on the
   machine; the app installs its companion itself.
4. **Themes**, including a Terminal theme.
5. **Mods**: as easy to write and add as herdr-app desktop mods. First mod:
   Plan Quotas.
6. **Notifications** when an agent needs input, also while the phone is locked,
   with nothing leaving the phone.
7. **Machines**: add, test, save, edit, remove.
8. **Files**: browse a machine, read text/code, open images, follow links,
   open a folder as a new project/workspace.
9. **Start agents**: machine, folder, agent kind, first message.
10. **Fast**: home paints the last known state instantly; chat streams
    smoothly on a mid-range Android phone.
11. **Automatic CI/CD and releases** (§7.9).

## 3. Non-goals

- Any multiplexer other than herdr-core.
- Running desktop gpui mods on the phone.
- Editing code on the phone beyond asking an agent.
- iOS in the first release (Flutter keeps it possible).
- A general SSH terminal app; the live terminal is a fallback view.
- Push servers, relays or accounts.

## 4. Anti-goals (a failure even if it works)

- Anything approved silently, by default, on a timeout, or by a mod.
- A chat that looks live but is stale, or a cached screen that accepts answers.
- Screen scraping as the main source of truth; more than one session model.
- Claude's palette or brand marks.
- A mod that can break the home list, the chat or approvals.

## 5. Constraints

- **Written from scratch.** No code is copied from other apps.
- **Engineering rules** (go into `AGENTS.md`):
  - Never kill a process you did not start: no `pkill -f`, `killall` or name
    kills; keep the PID of what you spawn. The owner's machines run other
    work (training runs, agents, herdr-core itself).
  - Never probe a live herdr-core with mutating methods and empty params: an
    empty `terminal.run` really starts something. Use labelled scratch
    terminals and remove them afterwards.
  - Anything that reaches a remote shell is validated or quoted, with an
    injection test; prefer argv (`machine.exec`, `terminal.run`) over strings.
  - Tests never depend on the clock, the CPU or another test: no fixed sleeps,
    no stopwatch bounds; poll for conditions, await events, inject clocks.
  - Measure performance on a real phone (profile build, real touch); mark
    desktop-only numbers as such.
  - Network, crypto and decoding run off the UI isolate.
  - Agent log fixtures are captured from real agents, not written by hand.
  - Conventional Commits (`type(scope): summary`); they drive the changelog
    and versions (§7.9).
- **herdr-core facts** (from `hc schema`, hc 0.1.23; re-read `rpc.discover`,
  never from memory):
  - Socket: `$XDG_RUNTIME_DIR/herdr-core/<session>.sock`, default session
    `default`; fall back to `/run/user/<uid>/herdr-core/` without
    `XDG_RUNTIME_DIR`. Newline-delimited JSON-RPC 2.0; `hello` with
    `framed: true` enables raw streams (`terminal.attach`).
  - Terminal status (OSC 7501 record): `state` is `idle | working | done |
    blocked | error`; `kind` is `permission | question | auth` when blocked;
    plus `msg`, `title`, `progress`, `app`.
  - `events.subscribe({labels?, docs?, terminal?, children_of?})`: snapshot,
    then every fact change in order.
  - `terminal.read`: screen plus history as text. `terminal.send` pastes text
    and presses Enter, waiting for a person's draft at the desk (up to 60 s);
    `terminal.keys` presses named keys; `terminal.interrupt` presses the
    program's stop key; `terminal.put` writes bytes beside a terminal
    (pasted images).
  - `file.read/write/edit`, `machine.exec` (with `on` for another machine).
  - `doc.get/set("herdr-app")` holds the desktop app's spaces/tabs layout with
    an optimistic `version`. It may contain non-terminal mod blocks and stale
    terminal ids; skip both.
  - `machine.add/list/connect`: one core can reach other machines over ssh.
- Android first; a sideloaded APK from the repo's releases.

## 6. Approaches considered

**Data path.**
- A. Phone speaks `hc` directly over SSH and parses agent logs itself. Nothing
  installed; but every parser runs on the phone, more bytes cross the radio,
  and background watching costs more.
- **B. Phone + a small companion beside herdr-core (chosen).** The app installs
  one binary per machine over SSH. It follows `hc` events, parses agent logs on
  the machine, sends the phone ready chat events, works out "needs you", runs
  mod collectors and sends phase changes cheaply for background watching.
  Cost: one binary per platform, version-locked to the app.

**Mod phone side.**
- **Declarative JSON views (chosen):** a mod's machine-side command prints JSON
  built from the app's blocks; any language; cannot break the app; themed for
  free.
- JavaScript in an embedded engine: freer, but an engine and an API to own.
- Web view: freest, off-theme, slower, a security surface.

**Framework.** Flutter (chosen): Android now, iOS possible later, SSH and
decoding in background isolates. Native Kotlin rejected: no iOS path.

**Notifications.** Push via a server (ntfy/UnifiedPush) rejected by the owner;
on-phone watching chosen (§7.7).

Owner picked B + declarative + Flutter + on-phone notifications.

## 7. The design

### 7.1 Parts

```
Phone (Flutter)                          Machine
 UI isolate: screens, view models         sshd
 Transport isolate per machine:           pocketd serve, one per phone link,
   SSH, framing, decode   <-- 1 SSH -->     on one exec channel
                                          hc socket   <-- pocketd is an hc client
                                          agent session logs (read by pocketd)
```

- **One SSH connection per saved machine**, one exec channel running
  `pocketd serve`, all traffic as multiplexed streams over it. A fault in one
  machine never touches another.
- Agents reached only through a saved machine's `hc` `machine.add` peers
  appear with status and the live terminal, but no chat, files or mods, dimmed
  with "Add this machine for chat". v1 installs no companion through
  `machine.exec`.
- **pocketd** (Rust):
  1. Connect to `hc`, subscribe to events, keep the terminal list.
  2. For each terminal running a known agent, find its session log (by cwd,
     pid and start time, per agent) and map it to **chat events** (§7.3).
     Unknown agents fall back to the terminal view.
  3. Phase: **hc status is the authority** for idle/working/done/blocked/
     error. On the owner's machine Claude Code, Codex and Antigravity already
     report it (`status.app` = `claude-code`, `codex`, `antigravity`; seen
     2026-12-09). The log adds detail (the ask's command and choices, the
     current action). An agent whose terminal never reports status shows
     "status unknown", with its chat still readable. The screen is read for
     two things only, never to guess the phase: the prompt on a blocked agent
     (its exact text, choices and keys, `docs/answering.md`), and the live
     status line of a working Claude or Codex agent (step and token count).
     (Unverified: omp, OpenCode, pi, Gemini reporting.)
  4. Run mod collectors on demand and on schedule (§7.6).
  5. Send phase changes cheaply for background watching (§7.7).
  6. Serve directory listings, file bytes, image bytes, link resolution.
  - Lives exactly as long as its exec channel; keeps no state on disk.
  - Builds: Linux x86_64 and arm64 first (WSL counts as Linux), macOS next;
    no native Windows (herdr-core runs in WSL there).
  - **Shipped inside the APK** and uploaded over SSH to
    `~/.pocketdevdesk/bin/pocketd-<app version>`, checksum verified. Shipping
    it in the APK works on offline machines and keeps one version source.
    The same binaries are also attached to each GitHub release. The app refuses a companion of another
    version.

### 7.2 Screens

Bottom tabs: **Agents · Projects · Machines · Settings**.

**Agents (home).** One list. Top switch: **Needs you | Projects | Machines**,
remembered.
- Needs you: groups Needs you → Working → Idle/Done, with counts.
- Projects: grouped under the project's logo (the repo's favicon, found by
  pocketd) with branch and ahead/behind.
- Machines: grouped by machine with link state.
- Card: agent-kind badge, title, project · machine · time in phase, a line of
  what it is doing now. Needs-you cards show the exact command or question and
  the answers (Allow/Deny/Always for permission; choices for questions,
  checkboxes and Submit for multi-select). Allow is a tap; a command the risk
  rules mark risky, and any "always…" choice, needs a hold; bulk answers get a
  confirm sheet with live data and take only normal-risk permission asks,
  never questions. A needs-you agent whose prompt the phone cannot read says
  "Needs you - open it to answer" and opens its screen.
- Plain terminals (a shell, not an agent) sit in a quiet "Terminals · N"
  section at the bottom, collapsed by default. They never need the person,
  never notify, never count as watched, and stay off the Projects tab. Tapping
  one opens its live screen with the keyboard.
- Subagents (Claude `Task`/`Agent`, agy `invoke_subagent`) show under their
  parent, collapsed to a count when idle.
- A Plan Quotas strip (mod) may sit at the top (§7.6).
- Stale or offline agents stay, dimmed, with the reason.
- **+** opens New agent: machine → folder (browse or recent) → agent kind
  (from `templates.list`, known agents, and Terminal for the machine's own
  shell) → optional first message. Started via `terminal.run` with labels, so
  the desktop herdr-app sees it too.

**Agent screen.** Native chat (default):
- User messages as bubbles, agent text as Markdown, thinking collapsed.
- Each tool call folds to one line (icon, verb, target, result); tap to expand;
  Edit/Write show a small diff; Bash shows the command and exit.
- Plans/todos as a checklist; subagents as nested, tappable threads.
- Approvals and questions inline, same component as the home card.
- Composer: pill, attach (photo → `terminal.put`), mic (system dictation),
  send, Stop (`terminal.interrupt`). Typed text survives failures. Send does
  not use `terminal.send` for agents: it can wait up to 60 s before its Enter.
  pocketd pastes, checks the screen fresh, presses Enter and confirms the text
  left the box (`docs/answering.md`).
- Sharing from other apps: Android's share sheet offers the app for text, images and
  any file. The phone copies a share into private staging (8 MB a file, 10 files,
  25 MB in all; anything over is named with its reason) and the app asks where it goes:
  a running agent's chat or a new agent. It lands in the composer (text in the draft,
  asking first if a draft exists; files uploaded beside the agent like attach) and is
  never sent by itself. One share at a time, never over an approval or a dialog.
- ⋮ menu: Terminal (live screen with a text line and a key row: Esc, Tab,
  arrows, Enter; every key is checked against a fresh screen), Files (at the
  agent's cwd), End agent (hold); names come from herdr-app, so there is no Rename.
- Paths and URLs in the chat are links: paths open the file viewer, images the
  photo viewer, URLs the browser.

**Projects.** Folders with agents or opened recently, per machine, with logos.
A project page shows its agents, Files and New agent here. "Open folder"
browses a machine and adds the folder as a project.

**Machines.** Saved machines with link state and companion version. Add:
host, port, user, key (generated on the phone or imported) or password,
optional jump host, hc session name. **Test** checks SSH, `hc` presence and
version, and the companion install, and says exactly what failed. Secrets in
Android keystore-backed storage.

**Settings.** Theme, Mods (list, enable per machine, errors), Notifications,
About (version, licences).

**Files** (from Projects, the agent menu or a path link). Directory list,
text/code viewer with syntax highlight and line jump, image viewer, rendered
Markdown. Read-only in v1.

### 7.3 Chat events (pocketd → phone)

One normalised stream per agent; the only thing the chat renders:

- `message {id, role: user|agent, text, streaming}`
- `thinking {id, text}`
- `tool {id, name, kind: read|edit|bash|search|web|task|other, title,
  input, status: running|ok|error, summary, diff?, output_tail?}`
- `plan {items[{text, status}]}`
- `subagent {id, parent_tool_id, title, model?, phase}` (its own stream by id)
- `ask {id, kind: permission|question|auth, subject, command?, choices[],
  risk}` and `ask_resolved {id, by: phone|desk|agent}`
- `phase {state, since}`, `usage {tokens?, cost?}`

- **Replay:** the phone asks "since cursor N" and gets only what it missed.
  The cursor is `(log file identity, byte offset)`, so pocketd re-parses from
  it after any restart and persists nothing.
- **Answering:** the `ask` comes from the prompt on screen, which decides its
  kind (hc may only raise it to permission or auth, never lower it). Before
  applying an answer, pocketd re-reads the screen and refuses if the prompt no
  longer matches; it moves the cursor one confirmed step at a time and presses
  Enter only on the chosen row. The rules, error codes and per-agent facts are
  in `docs/answering.md`. Testable with captured screens.
- **Fixtures:** each agent's mapper is tested against session logs and
  prompt screens captured from the real agent by a capture script in the repo.
- **Coverage:** native chat for Claude Code, Codex, agy and OpenCode (its
  SQLite sessions mirrored to JSONL under `~/.pocketdevdesk/opencode/`); omp, pi
  and Gemini not yet (`docs/TODO.md`). Prompts answered from the phone:
  Claude (permissions, folder trust, questions incl. multi-select and tabs),
  Codex (approvals, questions), agy (permissions, folder trust, questions incl.
  multi-select). Until mapped, an agent shows the terminal view in the chat
  slot with a "no chat view yet" note and the same keyboard.

### 7.4 Themes

- A theme is a JSON file: semantic colours (`background, surface, raised,
  text, muted, accent, attention, ok, danger, …`), ANSI 16 for the terminal
  view, font (sans | mono), corner radius scale, symbol set (`plain |
  terminal`).
- Built in: **Dark**, the default (warm graphite with an ivory accent, from
  the brand mark, so amber is the only colour at rest), **Light** (warm paper
  with an ink accent), **Terminal** (mono font, glyphs `● ⎿ ›`, square-ish
  corners, neutral grey with amber only as the accent and orange for
  attention; the first all-amber palette read as too yellow), and three from
  well-known schemes' own palettes: **Nord** (Frost accent, Aurora yellow
  attention), **Gruvbox** dark (blue accent, yellow attention) and
  **Catppuccin** Mocha (mauve accent, peach attention). Each has its own
  ANSI 16. In every theme attention differs from the accent, text is 7:1 and
  muted text 4.5:1 on every surface (`theme_test.dart`).
- Settings shows each theme as a small preview tile in its own colours.
- *(builder's call)* Import a herdr-app theme JSON (`colors.*`, `ansi[]`);
  themes can ship inside mods.

### 7.5 Built in, not mods

Project logos (with branch, ahead/behind) and subagents.

### 7.6 Mods

- **A mod is a folder** on a machine at `~/.config/pocketdevdesk/mods/<name>/`
  with `mod.json`. pocketd lists them; the phone shows them in Settings →
  Mods; nothing runs until the owner enables it for that machine.
- `mod.json`: `name, title, icon, version, collect: {argv, interval_s?,
  timeout_s}, places: ["page", "home_strip", "command"]`.
- `collect` runs on the machine (argv only, never a shell string) and prints
  **one JSON document of view blocks**: `card, row, stat, meter {value, max,
  label, resets_at}, chart {series}, list, text, markdown, badge,
  button {label, action}`, plus `strip` (compact form for the home strip).
  `action` re-runs `collect` with an argument, or opens a URL or file; it can
  never answer an agent.
- A mod's error, timeout or bad JSON shows in its own space only.
- Easy to make: `docs/MODS.md` documents the blocks, with a JSON schema and
  `pocketd mod check <dir>`; an agent on the desktop can write one in minutes.
- **Plan Quotas (bundled, first mod):** a collector that reads each installed
  agent's plan limits and usage on the machine (the owner's own desktop mod,
  `herdr-setup/herdr-app/mods/plan-quotas`, has a Python collector that is
  the owner's code and may be reused) and prints blocks. Page: a card per
  agent with limits, reset times, forecast. Strip: the tightest limit.

### 7.7 Notifications

On the phone only: no push server, no relay, no account; nothing leaves the
device.

- Settings → Notifications → "Notify me when an agent needs me", and a
  separate "also when one finishes". Android 13+ permission asked when turned
  on; refused keeps the switch off with the reason.
- While the setting is on **and at least one agent is working or blocked**,
  the app runs a quiet foreground service ("Watching N agents") that keeps
  each machine's link open with a background profile (longer keepalives, no
  chat streaming). pocketd sends only phase changes over it. When everything
  is idle or done, the service stops: nothing becomes blocked without first
  working, and the next app open resumes watching.
- A notification goes out the moment hc reports `blocked`; at most three per
  burst, then one summary; a flapping agent is announced at most once a
  minute; what was already blocked when the person left is not announced;
  opening the app clears them; one is withdrawn when its agent stops needing
  the person.
- Tap opens that agent's chat at the ask (`pocketdevdesk://agent/<machine>/<terminal>`).
- No answering from the notification in v1 (the command must be seen).
- The notification has the app's own sound (`res/raw/pdd_ask.wav`, channel `needs_you_v2`:
  Android fixes a channel's sound once made), not the person's default.
- Settings › Notifications › "Floating project chats" (off by default, Android 11+): each
  project (a folder on a machine) with an agent, idle ones and ones on a machine that is
  offline for now included, floats as an Android bubble over any app, and the person can
  drag it anywhere, like chat heads, with its own icon (the project's logo,
  drawn by the app as an adaptive icon, or its initials on a muted colour fixed by the
  project until a logo is known). They are posted while the app is open: Android floats
  only what a foreground app posts, and a bubble then stays afloat once the app is behind. The project touched last is in front
  (Android orders bubbles by last post, so they are posted oldest first); at most five. A
  bubble opens that project's chat on the agent the person had open last, or on the one that
  is asking, with a strip to switch between the project's agents. "Last open" is kept in the
  prefs (`bubbles.recent`) so the app and the bubble, two Flutter engines, agree. The quiet
  bubbles sit on the silent, default-importance channel `project_chats_v2` (bubbles need
  default importance or more); an ask takes its project's
  notification id on `needs_you_v2` and rings, and when it is answered the quiet bubble is
  posted again. A quiet bubble that floats has no copy in the shade; an ask keeps its own.
  Android floats every chat by itself only when the person chose "All conversations can
  bubble"; under "Selected conversations" each one waits in the shade for a tap. So the app
  checks that choice when the switch goes on and each time it comes to the front, opens
  Android's bubble page for the app if it is not "all", shows a "Let every project float"
  row until it is, and posts the bubbles again once it is. A bubble stays until the person drags it away, the project has no agent left, or it
  falls out of the newest five. The chat's back arrow in a bubble, with nothing to go back
  to, collapses the bubble and keeps its chat, as Android's back does. A floating bubble costs no battery of its own: Android
  draws it, and the app runs only while one is open. The bubble is its own activity with its own Dart entry (`bubbleMain`): the same data
  layer, no watch service, no notifications, so the person sees the command and answers
  there. Finished and error notices never float. Unverified on a phone: memory and battery
  cost of the second engine.
- Two more switches, both off by default: "reports an error" (herdr-core's `error`
  phase: `<title> reported an error`, never the raw error on the lock screen, withdrawn
  when the agent leaves `error`) and "turn ends" (working, then done or idle). No agent
  gives a verified task outcome yet, so nothing says "failed". Outcomes seen across a
  stale link are not announced: an agent that is or was just stale starts a new baseline.
- The app asks once to be exempt from battery optimisation, saying why. A dead
  link in the background is noticed within minutes and shown.
- Unverified on the owner's phone: battery cost and Doze network behaviour.
  Measure before release.

### 7.8 Performance and battery

- Paint the last known list and chat from a local cache at once, marked stale
  until the link confirms.
- Decode in the transport isolate; the UI isolate gets ready view models.
- Live subscriptions stop when the app is backgrounded (only §7.7 watching
  remains).
- Chat list virtualised; streaming updates only the changed message.
- Budgets measured on the owner's phone with profile builds.
- Battery saver (Android's power save mode, followed live) slows what runs on its
  own and keeps what the person asked for: links are pinged every 60 s instead of
  15 s (an ask still arrives at once; a dead link takes up to two minutes to find),
  the §7.7 watch holds no wake lock and says "battery saver: checks less often",
  repeating animations stop as with "Remove animations", and Settings ›
  Notifications says it is on. Nothing is turned off, and no ask waits for it.

### 7.9 CI/CD and releases

GitHub Actions in the public repo (free runner minutes, including macOS):

- **On every push and PR:** `flutter analyze`, `flutter test`, `cargo fmt
  --check`, `cargo clippy -D warnings`, `cargo test`; tests that need a real
  `hc` run against a herdr-core started in the job with scratch terminals.
  Branch protection on `main` requires these.
- **Versioning from commits:** release-please reads Conventional Commits on
  `main` and keeps a release PR open with the next version and the
  `CHANGELOG.md` section. Merging that PR tags `vX.Y.Z` and starts the release.
  Starts at 0.1.0. The Android versionCode is derived from the version
  (`major*1_000_000 + minor*1_000 + patch`) so it only ever increases; a check
  fails if `pubspec.yaml`, the app's version constant and the tag disagree.
- **On a tag:** build `pocketd` for each target (Linux x86_64/arm64 musl,
  macOS when added), bundle them into the APK as assets, build and sign one
  universal ARM APK (keystore and passwords in repository secrets), attach the
  APK and `SHA256SUMS` to the GitHub release with the changelog section as
  notes. A failed job leaves a draft release, never a half-published one.
- **Getting updates on the phone:** the app checks the latest GitHub release
  (public, anonymous, at most once a day and only while open) and shows
  "Update available" with the notes; tapping it downloads the APK, verifies
  it against `SHA256SUMS` and hands it to the Android installer. Obtainium
  also works with no token.
- Dependabot (or Renovate) for pub, cargo and Actions, grouped weekly.

## 8. Decided after review

- **Release order (owner approved):** milestone 1: machines, home list,
  native chat for Claude Code and Codex, answering prompts, CI. Milestone 2:
  omp and agy chats, files and links, new agents and projects. Milestone 3:
  notifications, mods with Plan Quotas, themes including Terminal, automatic
  releases polished.
- **Repo:** public, `pocketdevdesk`, under the owner's GitHub account (owner
  allowed public if it makes testing easier; it does: free CI minutes
  including macOS runners for the macOS companion, and anonymous release
  downloads for updates). Secrets stay in repository secrets; PRs from forks
  get none. New app id, its own signing key.
- **Commits:** carry their human author only, with no co-author trailer for AI tools.
- **Licence: Apache-2.0** *(my call; the owner asked for the best fit)*.
  Permissive, fits a public repo; includes a patent grant
  that MIT lacks; matches the owner's herdr-setup repo, whose Plan Quotas
  collector is reused.

## 9. Left to the builder

- App id: `dev.pocketdevdesk.app`.
- Exact default palette (prototype 2-4 palettes).
- pocketd wire format and framing: decided, see `docs/wire.md`.
- Whether to also write new agents/projects into the `herdr-app` doc (with
  the version check).
- Risk rules for "hold to allow".
- Order of mappers after the first four.
