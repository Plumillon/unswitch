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
| `plugin` | Claude Code plugin: `hooks/hooks.json` calls `unswitch ingest claude-code <event>` through `scripts/ingest.sh` |
| `.claude-plugin/marketplace.json` | Makes this repository a plugin marketplace |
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
make install    # builds build/unswitch and copies it to ~/.local/bin/unswitch
make app        # builds app/build/macos/Build/Products/Release/Unswitch.app
```

`BIN_DIR=/some/dir make install` installs elsewhere. The plugin finds `unswitch` in this order:
`$UNSWITCH_BIN`, `~/.local/bin/unswitch`, then `unswitch` on the `PATH` of the Claude Code process.

## Install the plugin

Install `unswitch` first (above), then, from your shell:

```bash
claude plugin marketplace add /absolute/path/to/this/repo   # or Plumillon/unswitch (private: needs your GitHub access)
claude plugin install unswitch@plumillon
```

Start a new Claude Code session; events appear in `~/.unswitch/events.jsonl`.

Uninstall:

```bash
claude plugin uninstall unswitch@plumillon
claude plugin marketplace remove plumillon
```

Validate after editing the plugin: `claude plugin validate ./plugin` and `claude plugin validate .`.

### How the hooks run

| Hook | Mode | Why |
|---|---|---|
| `SessionStart`, `UserPromptSubmit`, `Notification`, `Stop`, `PostToolUse`, `PostToolUseFailure` | `async: true` | Claude Code does not wait for them, so they can never delay a session. `PostToolUse` fires on every tool call; it writes only after a pending decision (see PRODUCT.md) |
| `SessionEnd` | synchronous, 2 s timeout | Not made async, so the record is written before Claude Code exits |

Hooks use exec form (`sh` + `args`), so the plugin path needs no quoting. `scripts/ingest.sh` exits
0 when `unswitch` is missing, and `unswitch ingest` exits 0 and prints nothing on every error: Claude Code adds
plain stdout from `SessionStart` and `UserPromptSubmit` hooks to the model's context.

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
