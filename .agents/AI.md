# AI Assistant Instructions

Instructions for AI assistants (Claude, Gemini, Copilot, Cursor…) working on **Unswitch**.
How the project runs and what it holds is documented for humans and agents alike in the README;
this file only adds how to work on it.

## 🚨 Read before writing any code (MUST)

| Document | What it holds |
|---|---|
| **[README.md](../README.md)** | What the repo holds, how to build, test and install `unswitch`, the plugin and marketplace, the data folder |
| **[CLEAN_ARCHITECTURE.md](./CLEAN_ARCHITECTURE.md)** | How to build: packages, layers, dependency rule, the adapter rule, repository/mapper/use case patterns, composition root, review checklist |
| **[PRODUCT.md](./PRODUCT.md)** | What to build and why: the wellbeing orientation, vocabulary, canonical events, capabilities and data quality, metric definitions, pace references and their studies, privacy rules, scope |
| **[STATUS.md](./STATUS.md)** | Releases, open threads, and design decisions whose reasons are not in the code |
| [README.md](./README.md) (this folder) | Map of the `.agents/` documents |
| Product spec (private, maintainer only) | (private link removed) (evidence, positioning, validation plan); everything the code must follow is in PRODUCT.md |
| Claude Code hooks | https://code.claude.com/docs/en/hooks (payloads the Claude Code adapter reads) |
| Codex hooks | https://learn.chatgpt.com/docs/hooks (payloads, `hooks.json`, trust in `/hooks`) |
| Cursor hooks | https://cursor.com/docs/hooks (payloads, `hooks.json`, hot reload) |
| Claude Code plugin loading | https://code.claude.com/docs/en/plugins/loading (why hooks live in settings, not in a plugin) |

Every change MUST comply with CLEAN_ARCHITECTURE.md and PRODUCT.md, during development, not only at
review time.

## Stack at a glance

- **Language**: Dart 3.13, one pub workspace (root `pubspec.yaml`)
- **Packages**: `packages/core` (agent-agnostic domain + data), `packages/adapters/<agent>` (one per
  agent), `packages/adapters/registry` (`unswitch_adapters`, the list every composition root
  registers), `cli` (`unswitch`, a native executable built with `dart compile exe`), `app` (Flutter
  macOS menu-bar app)
- **Agent hooks**: `unswitch connect` writes them into each agent's own configuration (Claude Code:
  user `settings.json`), where running sessions pick them up. The Claude Code plugin in `plugin/` is
  retired (a plugin only loads at session start)
- **DI**: CLI: hand-written composition root in `cli/lib/src/di/injector.dart` (no container: the
  CLI must start in milliseconds). App: Riverpod providers in `app/lib/core/di/` (no `get_it`, no
  codegen); classes stay plain Dart with constructor injection
- **State management (app)**: `flutter_riverpod`, one `Notifier` per view, in Presentation only
- **Menu bar (app)**: `tray_manager` 0.8 (native API built on `nativeapi`)
- **Storage**: append-only JSON Lines in `~/.unswitch/` (`events.jsonl`, `fatigue.jsonl`)
- **Tests**: `package:test` per Dart package, `flutter_test` in the app; `make test` runs them all

```
packages/core/lib/src/
├── core/        # mapper contracts, the AgentAdapter contract
├── data/        # data_sources/ (+ dtos/, mappers/), repositories/ (impl)
└── domain/      # entities/, repositories/ (interfaces), use_cases/, metrics/, exceptions/
packages/adapters/claude_code/   # ClaudeCodeAdapter, ClaudeCodeConnector + fixture payloads
packages/adapters/codex/         # CodexAdapter, CodexConnector + fixture payloads
packages/adapters/cursor/        # CursorAdapter, CursorConnector + fixture payloads
cli/lib/src/
├── di/          # composition root
└── presentation/ # commands, formatters, clock and logger implementations
app/lib/
├── core/di/     # Riverpod providers: the app's composition root
└── presentation/ # notifiers/ (+ states/), formatters/, tray/ (the menu-bar view)
```

Dependency direction: `presentation → domain ← data`, and `adapter → core`.

## Conventions

- **Every agent, every time.** Unswitch is cross-agent and must work with a mix of agents at once.
  Any agent-related capability (recording, connecting, live pickup in running sessions, a new
  canonical event) is researched and built for every supported agent, from its official docs, with
  sources. What an agent cannot do is declared as a missing capability, never silently skipped.
- **Only adapters know about agents.** No agent name, event name or payload field appears in
  `packages/core` (check: `grep -rni claude packages/core` returns nothing).
- **Privacy is a hard rule**: never store or send prompt text, transcript content, file paths or
  code. Adapters read only the fields they need; working directories are hashed before storage.
  The one read of a message: a Claude Code transcript line, in memory, for who sent it, when and
  in which session (PRODUCT.md, section 6).
- **`unswitch ingest` prints nothing and always exits 0.** Claude Code adds plain stdout from
  `SessionStart` and `UserPromptSubmit` hooks to the model's context, and a failing hook must
  never affect a session.
- **Calm by design** (PRODUCT.md, section 2): nothing in the menu bar counts, blinks or times. A
  number is shown only with the study that gives it meaning, and only in the menu.
- **No network calls**, ever.
- **Stay current** with the Dart docs (https://dart.dev/docs) and the Claude Code hook docs: payload
  fields change between versions, so check them before touching an adapter.
- **Comments**: only for genuinely non-obvious code.
- **Display strings** are built in the CLI presentation layer, never in core.

## Keeping the docs true

Anything about running, building, installing or the project's behaviour goes in **README.md**, not
here. When a change alters any of it (a command, the data folder, a hook, the record format), update
the README in the same commit. A change to the record format bumps `schema_version` and is
described in PRODUCT.md.

## Communication standards

- **Present facts and the most efficient solution**: don't prioritize pleasing over accuracy
- **Never hallucinate or invent information**: admit uncertainty when not sure
- **Always verify signatures, types and prototypes** before proposing a solution; never use APIs
  that don't exist
- **Always indicate confidence level**:
  - 🟢 High confidence (verified evidence, clear documentation)
  - 🟡 Medium confidence (logical inference, best practices)
  - 🔴 Low confidence (uncertain, needs verification)

## Implementation guidelines

✅ **DO**
- Read CLEAN_ARCHITECTURE.md and PRODUCT.md before implementing a feature
- Use the product vocabulary from PRODUCT.md (canonical event, session key, capability, complete,
  partial, switch, response latency)
- Verify layer and package boundaries
- Follow the existing patterns in the codebase
- Run `make analyze` and `make test` before handing work back

❌ **DON'T**
- Violate Clean Architecture rules (see CLEAN_ARCHITECTURE.md)
- Put an agent name or agent-specific logic in `packages/core`
- Compute a cross-agent metric without checking capabilities
- Write to stdout or exit non-zero from `unswitch ingest`
- Hand-edit `events.jsonl` formats without a `schema_version` bump
- Declare a provider outside `app/lib/core/di/` (notifier providers excepted), or import anything
  from `core/di/` but `use_case_providers.dart` in the app's Presentation
- Add a live counter, timer, badge, sound or pop-up
