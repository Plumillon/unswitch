<p align="center">
  <img src="app/macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png" width="128" alt="Unswitch icon: a gauge">
</p>

<h1 align="center">Unswitch</h1>

<p align="center">
  A calm menu-bar companion for people who run several AI coding agents at once.<br>
  It helps you slow down, never the agents.
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="License: GPL-3.0"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-lightgrey" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/built%20for-Claude%20Code-d97757" alt="Built for Claude Code">
</p>

<p align="center">
  <img src="docs/screenshots/panel.png" width="340" alt="The panel under the menu-bar gauge: Busy, finish one thing first, with switches, pause and sessions">
</p>

Running many agents in parallel makes **you** the bottleneck: you switch from session to session
faster than you can settle into any of them. Unswitch watches that pace, not your work, and tells
you calmly when it is too much.

- **A gauge in the menu bar.** Its needle shows your attention load over the last hour: calm, busy
  or overloaded. It never shows a number and never blinks.
- **One thing to do.** Click it: the level, one plain action ("Finish one thing first."), and the
  three figures behind it: switches an hour, the pause going on now, sessions open. Each figure
  has its limit marked, and says when it is past it.
- **A warning only when it matters.** When you are overloaded, a short note in your agent's chat as
  you send your next prompt, and a Mac notification. At most once an hour.
- **A look back.** Each day's time calm, busy and overloaded, beside how tired you felt.
- **Numbers from studies, not guesses.** Every default comes from published research, checked
  against its source, and you can change every one.

| Last hour | History | Settings |
|---|---|---|
| <img src="docs/screenshots/last-hour.png" alt="The Last hour window" width="260"> | <img src="docs/screenshots/history.png" alt="History: each day split into calm, busy and overloaded, with fatigue" width="260"> | <img src="docs/screenshots/settings.png" alt="Settings: warnings, agents, fatigue, general" width="260"> |

## Install

With [Homebrew](https://brew.sh):

```bash
brew tap plumillon/tap
brew trust plumillon/tap   # Homebrew 7 asks to trust a tap before using it
brew install --cask unswitch
```

This also puts the `unswitch` command on your PATH. Before uninstalling, run `unswitch disconnect`
to remove its hooks from your agents.

Or download the latest `Unswitch-<version>.dmg` from
[Releases](https://github.com/Plumillon/unswitch/releases), open it and drag Unswitch into
Applications. The app is signed and notarized by Apple. On first launch a short walkthrough
connects your agents and asks to send notifications.

<p align="center">
  <img src="docs/screenshots/welcome.png" width="420" alt="The first-launch walkthrough">
</p>

## Agent support

| Agent | Status |
|---|---|
| **Claude Code** | Built for it, and used daily by its maintainer |
| Codex CLI | An adapter is included, but it is **untested** in real use |
| Cursor | An adapter is included, but it is **untested** in real use |

If you use Codex or Cursor, your reports are very welcome: open an issue, and attach the file from
**Send feedback** in the app (it holds no prompt).

## Privacy

- Unswitch makes no network calls. Everything stays in `~/.unswitch/` on your Mac.
- It never stores or sends your prompts. It reads who sent each message (you or an agent) and when,
  nothing else; project folders are hashed before being stored.
- It changes nothing in your agents except adding its hooks to their configuration, and keeps a
  backup of each file before its first change.

The rules behind these promises are in [.agents/PRODUCT.md](.agents/PRODUCT.md), section 6.

## Built with AI

Unswitch was built with AI: its code, design and documentation were written with
[Claude Code](https://code.claude.com/docs), Anthropic's coding agent, directed and
tested by its maintainer. The studies behind its numbers were checked by reading their sources.

## License

Unswitch is free software under the [GNU General Public License v3.0](LICENSE): you can use,
study, share and change it; copies you distribute must stay under the same license. The bundled
Manrope font is under the SIL Open Font License (`app/assets/fonts/OFL.txt`).

Contributions are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). If Unswitch helps you, you can
support its development through [GitHub Sponsors](https://github.com/sponsors/Plumillon).

---

# Development

Product rules: [.agents/PRODUCT.md](.agents/PRODUCT.md). Architecture:
[.agents/CLEAN_ARCHITECTURE.md](.agents/CLEAN_ARCHITECTURE.md).

## What is in the repo

| Path | What it is |
|---|---|
| `packages/core` | `unswitch_core`: canonical events, the JSONL store, metrics. Agent-agnostic |
| `packages/adapters/claude_code` | `unswitch_claude_code`: maps Claude Code hook payloads to canonical events |
| `packages/adapters/codex` | `unswitch_codex`: the same for the Codex CLI |
| `packages/adapters/cursor` | `unswitch_cursor`: the same for Cursor |
| `packages/adapters/registry` | `unswitch_adapters`: the list of adapters both executables register |
| `cli` | `unswitch`, the native executable and the only writer of the data folder |
| `plugin`, `.claude-plugin` | The retired Claude Code plugin (see "Connect your agents"); its script is a no-op |
| `app` | `Unswitch.app`, the Flutter macOS menu-bar app (Riverpod). Reads the data folder, never writes it |

## Requirements

- macOS 14 or later to run the app (the bundled `unswitch` needs it); building needs a current Xcode
- Flutter 3.47 or later (ships Dart 3.13), Xcode for the app
- Claude Code. The Codex CLI (a version with hooks: the Homebrew 0.46.0 has none) and Cursor
  have adapters, untested in real use

## Build, test, install

```bash
make get        # dart pub get for the whole workspace
make analyze    # dart analyze in every package, flutter analyze in the app
make test       # every test suite (the CLI tests compile unswitch)
make check-core # fails if packages/core names an agent
make install    # builds build/unswitch and copies it to ~/.local/bin/unswitch; then `unswitch connect`
make app        # builds app/build/macos/Build/Products/Release/Unswitch.app
make icon       # redraws the app icon (tool/make_icon.swift) at every size
make release    # signed, notarized disk image: see Distribution
```

`BIN_DIR=/some/dir make install` installs elsewhere. The plugin finds `unswitch` in this order:
`$UNSWITCH_BIN`, `~/.local/bin/unswitch`, then `unswitch` on the `PATH` of the Claude Code process.

## Connect your agents

Install `unswitch` first (`make install`), then:

The easy way: open `Unswitch.app`. On a first launch it shows one **Set up** button: it connects every
configuration it found and asks to send notifications. The same screen then explains how to read
Unswitch on an example card. A test warning is optional.
`UNSWITCH_OPEN=welcome` opens it again in development. The app carries its own `unswitch`
(`Contents/Helpers/unswitch`) and points the hooks at it.

From a terminal:

```bash
unswitch connect                      # every configuration found (see below)
unswitch connect --config-dir DIR     # another folder: remembered from then on
unswitch status                       # which configurations are connected
unswitch disconnect                   # removes Unswitch's hooks, nothing else
```

What is found automatically, for each agent with a connector (Claude Code, Codex, Cursor):
- its default configuration (`~/.claude`, `~/.codex`, `~/.cursor`) and `$CLAUDE_CONFIG_DIR` or
  `$CODEX_HOME` when set;
- the profiles of tools that relocate it (list and sources in `.agents/PRODUCT.md`, section 10b):
  Orca, Aperant, CCS, and the `~/.claude-*` habit for Claude Code, Orca's accounts for Codex; only
  folders that hold the agent's own files;
- a configuration file that is a symbolic link (CCS shares `~/.claude/settings.json` this way) is
  counted once and written through, so the link stays;
- folders added by hand (`--config-dir`, or "Add" in Settings), kept in `~/.unswitch/connections.json`.

Orchestrators that run agents with your normal configuration (most of them) need nothing: their
sessions use the hooks in `~/.claude`.

Keeping current: once anything is connected, the installed app connects new configurations
(a new Orca profile) on launch and every 30 minutes, and repairs hooks whose `unswitch` is gone.
It never moves a working connection, and a build run from its build folder never connects anything
by itself.

`connect` writes Unswitch's hooks into Claude Code's user `settings.json`. **Sessions already
running pick them up by themselves** (Claude Code watches that file), so nobody restarts anything.
A Claude Code plugin cannot do that: plugins load only at session start or on `/reload-plugins`,
which is why Unswitch no longer ships one.

- Every hook it writes ends with `# unswitch`; `disconnect` removes exactly those.
- Before its first change to a file it keeps the original as `settings.json.unswitch-backup`, and it
  writes atomically (temporary file, then rename).
- It only touches a configuration folder that already exists, and leaves a file it cannot read
  untouched.
- Hooks call `unswitch` by absolute path in shell form and ignore any failure: a missing binary never
  shows in a session.

### Codex and Cursor

- **Codex** (`~/.codex/hooks.json`, https://learn.chatgpt.com/docs/hooks): Codex runs a new hook only
  once you trust it. After `connect`, open `/hooks` in Codex and trust the Unswitch hooks once;
  `connect` reminds you. Unswitch never writes that trust itself. Its hooks are added after
  existing ones, because Codex records trust by position.
- **Cursor** (`~/.cursor/hooks.json`, https://cursor.com/docs/hooks): reloaded on save. Cursor has no
  hook for a pending decision, so decisions are not counted for it, and no way to show a message in
  its chat without blocking the prompt: its warnings come as a macOS notification. Its prompt hook
  always answers `{"continue":true}`, so it can never block a prompt.
- Cursor also runs Claude Code's hooks; the Claude Code adapter ignores those calls, so a Cursor
  session is counted once.

### Testing Codex and Cursor prompt counting

Claude Code's prompts are counted from its transcript, which says who sent each message. Codex and
Cursor still count from their prompt hook, which may also fire for turns the agent starts on its
own (Cursor: a `stop` hook's `followup_message` is "automatically submitted as the next user
message") or miss messages sent during a turn. To find out, a tester runs:

```bash
unswitch diagnose start    # notes how the agent reports prompts, never any text
# in the agent: send a prompt, send one while it works, let something run in the background
unswitch diagnose report   # prints hook calls and transcript structure; send this
unswitch diagnose stop     # turns it off and deletes what it noted
```

The report holds times, event names, IDs, field names and short labels (`user_message`,
`human`…), never the prompt, a message or a tool's content.

In the app, **Send feedback…** (menu, panel, or the Feedback tab) does the same without a
terminal: the person writes a few words, can turn on "Note how my agents report prompts", and
clicks **Create report file**. The file lands on the Desktop and is shown in Finder: their words,
app and macOS versions, connected agents, the last 7 days' figures, and the diagnosis if it was
on. They send it however they like; nothing is sent by the app.

### How the hooks run (Claude Code)

| Hook | Mode | Why |
|---|---|---|
| `SessionStart`, `Notification`, `Stop`, `PostToolUse`, `PostToolUseFailure` | `async: true` | Claude Code does not wait for them, so they can never delay a session. `PostToolUse` fires on every tool call; it writes only after a pending decision (see PRODUCT.md) |
| `UserPromptSubmit` | waited for, 5 s timeout | Its output may carry a warning. It stores nothing: prompts are counted from the transcript (below) |

**Prompts come from the transcript.** Claude Code's prompt hook also fires for turns it starts on
its own and skips messages queued during a turn, so every hook of a session reads the transcript
lines added since the last read (`~/.unswitch/transcript-cursors.json`) and counts only those
Claude Code labels as sent by the person. Each line is decoded in memory; only who, when and which
session are kept.
| `SessionEnd` | synchronous, 2 s timeout | Not made async, so the record is written before Claude Code exits |

`unswitch ingest` exits 0 and prints nothing on every error: Claude Code adds plain stdout from
`SessionStart` and `UserPromptSubmit` hooks to the model's context.

`plugin/` and `.claude-plugin/` are the retired plugin. Its script now does nothing, so sessions that
still hold it until they restart don't record events twice; delete both folders once none is left.

## Load indicator, warnings, history, settings

The rules and their sources are in [.agents/PRODUCT.md](.agents/PRODUCT.md), section 3b.

- **Live:** `unswitch load`, and the menu-bar gauge: its needle on calm, busy or overloaded, the
  panel under it for the figures.
- **Chat warning:** when overloaded, as you submit a prompt, at most once an hour. To check it
  reaches your chats: `unswitch test-warning` (or "Send a test warning" in Settings): for 10 min,
  every session where you send a prompt shows one test line, as a notice the model never sees.
  `unswitch status` says which sessions showed it, and which `unswitch` each configuration calls.
- **System notification:** the app also shows each warning as a macOS notification (Settings: "Also
  show a macOS notification"). macOS asks for permission once. For a notification that stays until
  dismissed: System Settings › Notifications › Unswitch › Alerts.
- **Keep the copies in step:** the app's own `unswitch` (`make install-app`) and the one in
  `~/.local/bin` (`make install`) are separate copies; hooks call whichever "Connect all" or
  `unswitch connect` last chose, so update both after a change. Claude Code's
  prompt hook is waited for (5 s timeout) so it can print the warning; it takes about 25 ms on a
  30-day history. Re-run `unswitch connect` after updating so existing hooks are rewritten.
- **Last hour, History and Settings:** the app's window, from the panel's ⋯ or the right-click
  menu. Last hour is the panel, larger; History shows each day's time calm, busy and overloaded
  with your fatigue; Settings keeps the limits under Advanced, their studies under "Why these
  numbers".
  Settings are saved to `~/.unswitch/settings.json`; the last warning time to
  `~/.unswitch/last-warning`.
- **Development:** `UNSWITCH_OPEN=now` (or `history`, `settings`) opens the window at launch when the
  app is started from a shell.

## The menu-bar app

`make app`, then open `app/build/macos/Build/Products/Release/Unswitch.app` (or copy it to
`/Applications`). It has no window and no Dock icon: only the gauge in the menu bar, its needle on the
level (no needle while it is too early to say). Click it for the level at a glance (a small panel
under the gauge that closes when you click elsewhere); right-click it for the menu. The glyphs are
drawn by `swift tool/make_tray_icons.swift app/assets/tray`; the font, Manrope, is bundled under
the SIL Open Font License (`app/assets/fonts/OFL.txt`).
`UNSWITCH_OPEN=glance` opens the panel at launch in development. What it shows, and
what it never shows, is in [.agents/PRODUCT.md](.agents/PRODUCT.md), sections 2 and 3.

- It follows `events.jsonl` live: it reads new lines on every file event and every 2 seconds.
- It is not sandboxed (`macos/Runner/*.entitlements`), so it can read `~/.unswitch/`. Distribution
  is outside the Mac App Store, as a signed and notarized app.
- `UNSWITCH_HOME` is honoured when the app is started from a shell
  (`UNSWITCH_HOME=/tmp/x app/build/.../Unswitch.app/Contents/MacOS/Unswitch`), not when it is opened
  from Finder.

## Commands

```bash
unswitch ingest <agent> <native-event>   # payload on stdin; used by hooks, silent, always exits 0
unswitch fatigue <1-5> [--day YYYY-MM-DD]  # fatigue for today, or a past day you forgot (the app also asks, from 17:00)
unswitch load                            # the live load indicator: steady, stretched, overloaded
unswitch report [--days N] [--by-agent]  # daily table, default 7 days
```

In `unswitch report`, a value suffixed with `*` is **partial**: it was computed without the agents listed
under the table, because they do not emit the events the metric needs.

## Data folder

`~/.unswitch/` (override with `UNSWITCH_HOME`):

| File | Content |
|---|---|
| `events.jsonl` | One canonical event per line, append-only |
| `fatigue.jsonl` | One fatigue score per line, append-only |
| `pending/` | One empty file per session waiting for a decision, removed when it is answered |

Each record is written with one `write` call under an exclusive file lock, so a reader tailing the
file (the menu-bar app) only ever sees whole lines; readers also ignore a last line without a
newline. No prompt text, path or code is ever stored (see PRODUCT.md, section 4).

## Distribution

`make release` (`tool/release.sh`) builds `build/release/Unswitch-<version>.dmg`: every nested
binary and the app signed with the hardened runtime (Developer ID only: ad hoc signatures carry no
Team ID, so under it the app refuses its own frameworks), the app notarized and stapled, then the disk
image signed, notarized and stapled. It needs:

- `UNSWITCH_SIGN_IDENTITY`: a "Developer ID Application" certificate (Apple Developer Program), or
  `-` for an ad hoc image that only opens on the Mac that built it;
- `UNSWITCH_NOTARY_PROFILE`: a keychain profile saved once with
  `xcrun notarytool store-credentials`. Without it, nothing is notarized.

After a release, update the Homebrew cask in
[Plumillon/homebrew-tap](https://github.com/Plumillon/homebrew-tap) (`Casks/unswitch.rb`): its
`version` and the disk image's `sha256` (`shasum -a 256 build/release/Unswitch-<version>.dmg`), then
check it with `brew audit --cask --online plumillon/tap/unswitch`.

The image's window (`tool/make_dmg.sh`) shows the app and an Applications shortcut on a background
that says "Drag Unswitch into Applications" (`tool/make_dmg_background.swift`). Finder lays it out
through AppleScript, so macOS may ask once to let the terminal control Finder. Eject any mounted
Unswitch image before releasing: a mounted image blocks its notarization upload, silently.

The bundled `unswitch` needs `com.apple.security.cs.allow-unsigned-executable-memory`
(`tool/helper.entitlements`): under the hardened runtime without it, the `dart compile exe`
binary is killed at launch (checked with Dart 3.13.4).
