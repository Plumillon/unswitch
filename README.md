# Unswitch

A calm menu-bar companion for people who run several AI agents at once: it helps you slow down,
never the agents. A glyph tells you quietly when something is ready; its menu says what, and how
your pace compares with what studies found. A command-line report measures your baseline.

Product rules: [.agents/PRODUCT.md](.agents/PRODUCT.md). Architecture:
[.agents/CLEAN_ARCHITECTURE.md](.agents/CLEAN_ARCHITECTURE.md).

## What is in the repo

| Path | What it is |
|---|---|
| `packages/core` | `unswitch_core`: canonical events, the JSONL store, metrics. Agent-agnostic |
| `packages/adapters/claude_code` | `unswitch_claude_code`: maps Claude Code hook payloads to canonical events |
| `packages/adapters/registry` | `unswitch_adapters`: the list of adapters both executables register |
| `cli` | `unswitch`, the native executable and the only writer of the data folder |
| `plugin`, `.claude-plugin` | The retired Claude Code plugin (see "Connect your agents"); its script is a no-op |
| `app` | `Unswitch.app`, the Flutter macOS menu-bar app (Riverpod). Reads the data folder, never writes it |

## Requirements

- macOS
- Flutter 3.47 or later (ships Dart 3.13), Xcode for the app
- Claude Code with plugin support

## Build, test, install

```bash
make get        # dart pub get for the whole workspace
make analyze    # dart analyze in every package, flutter analyze in the app
make test       # every test suite (the CLI tests compile unswitch)
make check-core # fails if packages/core names an agent
make install    # builds build/unswitch and copies it to ~/.local/bin/unswitch; then `unswitch connect`
make app        # builds app/build/macos/Build/Products/Release/Unswitch.app
```

`BIN_DIR=/some/dir make install` installs elsewhere. The plugin finds `unswitch` in this order:
`$UNSWITCH_BIN`, `~/.local/bin/unswitch`, then `unswitch` on the `PATH` of the Claude Code process.

## Connect your agents

Install `unswitch` first (`make install`), then:

The easy way: open `Unswitch.app`. On a first launch it opens Settings, where **Connect all**
connects every configuration it found, in one click. The app carries its own `unswitch`
(`Contents/Helpers/unswitch`) and points the hooks at it.

From a terminal:

```bash
unswitch connect                      # every configuration found (see below)
unswitch connect --config-dir DIR     # another folder: remembered from then on
unswitch status                       # which configurations are connected
unswitch disconnect                   # removes Unswitch's hooks, nothing else
```

What is found automatically, for each agent with a connector (Claude Code today):
- its default configuration (`~/.claude`) and `$CLAUDE_CONFIG_DIR` when set;
- the profiles of tools that relocate it (list and sources in `.agents/PRODUCT.md`, section 10b):
  Orca, Aperant, CCS, and the `~/.claude-*` habit; only folders that hold Claude Code's own files;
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

### How the hooks run

| Hook | Mode | Why |
|---|---|---|
| `SessionStart`, `UserPromptSubmit`, `Notification`, `Stop`, `PostToolUse`, `PostToolUseFailure` | `async: true` | Claude Code does not wait for them, so they can never delay a session. `PostToolUse` fires on every tool call; it writes only after a pending decision (see PRODUCT.md) |
| `SessionEnd` | synchronous, 2 s timeout | Not made async, so the record is written before Claude Code exits |

`unswitch ingest` exits 0 and prints nothing on every error: Claude Code adds plain stdout from
`SessionStart` and `UserPromptSubmit` hooks to the model's context.

`plugin/` and `.claude-plugin/` are the retired plugin. Its script now does nothing, so sessions that
still hold it until they restart don't record events twice; delete both folders once none is left.

## Load indicator, warnings, history, settings

The rules and their sources are in [.agents/PRODUCT.md](.agents/PRODUCT.md), section 3b.

- **Live:** `unswitch load`, the menu ("Load: …") and the glyph ◈ when overloaded.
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
- **Dashboard, History and Settings:** the app's window, from "Dashboard…", "History…" and
  "Settings…" in the menu. The Now tab shows the menu's figures with their thresholds and sources,
  and today's full report.
  Settings are saved to `~/.unswitch/settings.json`; the last warning time to
  `~/.unswitch/last-warning`.
- **Development:** `UNSWITCH_OPEN=now` (or `history`, `settings`) opens the window at launch when the
  app is started from a shell.

## The menu-bar app

`make app`, then open `app/build/macos/Build/Products/Release/Unswitch.app` (or copy it to
`/Applications`). It has no window and no Dock icon: only the glyph in the menu bar, ◯ when nothing
is ready, ◉ when an agent finished or needs a decision. Click it for the menu. What it shows, and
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
unswitch fatigue <1-5>                   # end-of-day fatigue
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

Not done yet: a Developer ID signed and notarized DMG needs an Apple Developer Program membership.
The plugin is distributed from this repository as a GitHub marketplace.
