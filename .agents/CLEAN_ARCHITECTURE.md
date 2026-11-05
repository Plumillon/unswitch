# Clean Architecture Guidelines

This document defines the Clean Architecture principles that **MUST** be followed in Unswitch. All code changes, reviews, and investigations must respect these architectural boundaries.

## SOLID Principles

All code in this project must respect SOLID principles:

### Single Responsibility Principle (SRP)
- Each class should have one, and only one, reason to change
- A class should have only one job or responsibility
- Separate concerns into different classes

### Open/Closed Principle (OCP)
- Software entities should be open for extension, but closed for modification
- Use inheritance, interfaces, and composition to extend behavior
- Adding an agent is the reference case: a new adapter package, nothing modified in core

### Liskov Substitution Principle (LSP)
- Subtypes must be substitutable for their base types
- Every `AgentAdapter` must honour the same contract: return null for events with no canonical
  meaning, never throw on a malformed payload, never let private content out of the adapter

### Interface Segregation Principle (ISP)
- Many client-specific interfaces are better than one general-purpose interface
- Clients should not be forced to depend on interfaces they don't use
- Reading signals (`AgentSignalRepository`) and reading capabilities
  (`AgentCapabilitiesRepository`) are separate interfaces: the app will need the second, never the
  first

### Dependency Inversion Principle (DIP)
- High-level modules should not depend on low-level modules; both should depend on abstractions
- Abstractions should not depend on details; details should depend on abstractions
- Use interfaces/abstract classes to invert dependencies

## The Dependency Rule

**Core Principle**: Source code dependencies can only point inwards. Nothing in an inner circle can
know anything at all about something in an outer circle.

- Names, functions, classes, or any other named software entity declared in an outer layer must not
  be referenced by code in an inner layer
- Data formats declared in an outer layer must not be used by an inner layer
- This rule ensures that outer layers (mechanisms, frameworks, details) never influence inner layers
  (policies, business logic)

## Package and Layer Structure

The repo is one pub workspace. Packages are split by **who may know about agents**; inside a
package, code is organized **layer-first**:

```
packages/core/                 unswitch_core: agent-agnostic
  lib/src/
  ├── domain/        # Entities, repository interfaces, use cases, metrics, domain exceptions
  │       ↑ (implemented by)
  ├── data/          # Repository implementations, data sources, DTOs, mappers
  └── core/          # Cross-cutting contracts: Mapper, AgentAdapter
  lib/unswitch_core.dart  # public API: the domain
  lib/data.dart                  # data layer, for composition roots only
  lib/adapter.dart               # what an adapter package needs, nothing more

packages/adapters/<agent>/     unswitch_<agent>: knows one agent, depends on core
packages/adapters/registry/    unswitch_adapters: the list of adapters, shared by every composition root

cli/                           unswitch_cli: the "unswitch" executable
  lib/src/
  ├── presentation/  # Commands, table formatter, Clock and Logger implementations
  └── di/            # Composition root

plugin/                        Retired Claude Code plugin (no-op script), kept until no session holds it
app/                           unswitch_app: Flutter macOS menu-bar app, read-only
  lib/
  ├── core/di/       # Riverpod providers: the composition root
  └── presentation/  # notifiers/ (+ states/), formatters/, tray/
```

Dependency direction: `presentation → domain ← data`, `adapter → core`. `core/` holds contracts
importable by any layer, but it MUST NOT contain business rules.

## Critical Rules - NO EXCEPTIONS

### 1. No Layer Violations

Dependencies only flow inward (toward Domain):

- ❌ `domain/` cannot import from `data/`, `core/adapters/`, an adapter package or the CLI
- ❌ `data/` cannot import from the CLI
- ✅ `data/` can import from `domain/` (to implement interfaces)
- ✅ The CLI presentation layer imports the domain API (`unswitch_core.dart`)
- ✅ Only the composition roots (`cli/lib/src/di/`, `app/lib/core/di/`) import `data.dart`,
  `adapter.dart` and adapter packages

**Quick check**: any `import '.../data/...'` inside `packages/core/lib/src/domain/`, or any import of
`package:unswitch_core/data.dart` outside `cli/lib/src/di/` and tests, is a violation.

### 2. The Adapter Rule

Only adapters know about specific agents.

- ❌ No agent name, native event name, or native payload field in `packages/core` (code, comments,
  tests or fixtures). Core tests use fake agents (`agent-a`, `agent-b`)
- ✅ An adapter implements `AgentAdapter` (`packages/core/lib/src/core/adapters/agent_adapter.dart`):
  it declares its **capabilities** and maps one native event to a `NativeSignalDto`, or to null
- ✅ An adapter reads only the fields it needs. It never reads prompt text, messages, file paths
  other than the working directory (which core hashes), or code. One exception, decided
  2026-11-05: `mapTranscriptLine` decodes a transcript line in memory to read who sent it, when
  and in which session, because only the transcript tells the person's prompts from the agent's
  own turns (Claude Code). Nothing else of the line leaves the adapter
- ✅ An adapter never throws on a malformed payload: it returns null
- ✅ An adapter says how its agent shows the person a message from a hook
  (`warningOutput`), or returns null when it has no such way. The wording is never its job:
  presentation formats it, `AgentReplyRepositoryImpl` writes the adapter's output to stdout
- ✅ An adapter package may also implement `AgentConnector`
  (`packages/core/lib/src/core/adapters/agent_connector.dart`): where its agent's configuration
  lives (defaults, environment, and `searchPatterns` for launchers that keep one folder per
  profile, recognised by their `markers`), how Unswitch's hooks are added to, read from and
  removed from it, as pure functions on the parsed configuration, and `afterConnecting`: what the
  person still does in the agent itself (Codex: trust the hooks in `/hooks`), or null. `AgentConnectionRepositoryImpl` does the reading and writing, through
  `ConfigFileDataSource`
- ✅ Every mapping is covered by a fixture test (a real-shaped payload in `test/fixtures/`)

**Adding an agent** = one new package in `packages/adapters/`, its capability declaration, fixture
tests, and one line in `registeredAdapters` (plus `registeredConnectors` when it can be connected)
in `packages/adapters/registry`, plus the package in the root `pubspec.yaml` workspace and the
Makefile `PACKAGES` and `test` lists. Core, metrics, the CLI
and the app stay unchanged.

### 3. Mappers and DTOs

- **DTOs**: `packages/core/lib/src/data/data_sources/dtos/`, shapes tied to a source
- **Mappers**: `packages/core/lib/src/data/data_sources/mappers/`, tied to specific data sources
- **Contracts**: `packages/core/lib/src/core/mappers/`: `Mapper<From, To>`, `FromMapper<From, To>`,
  `ToMapper<From, To>`
- **Usage**: mappers, adapters included (an adapter is the mapper of one agent's native format), are
  ONLY called inside repository implementations
- ❌ NEVER call mappers or adapters from the CLI presentation layer
- ❌ NEVER call mappers from the domain layer (entities, use cases, metrics)
- ✅ ONLY call them from `*_repository_impl.dart`

**One mapper per (entity, data source) pair.** `AgentEventMapper` speaks `events.jsonl` lines,
`FatigueEntryMapper` speaks `fatigue.jsonl` lines, each adapter speaks its agent's payloads.
- ❌ A mapper that branches on which source produced its input
- ✅ Two mappers with no knowledge of each other, each dumb about one shape

**An outgoing wire shape is a mapper too.** The JSON written to a file is built by the mapper's
`mapTo`, never with `jsonEncode({...})` inside a repository. The wire names of canonical events
(`session.start`, `human.input`…) live in `AgentEventMapper` and nowhere else.

```dart
// packages/core/lib/src/core/mappers/mapper.dart
abstract class Mapper<From, To> implements FromMapper<From, To>, ToMapper<From, To> {}
abstract class FromMapper<From, To> { To mapFrom(From from); }
abstract class ToMapper<From, To>   { From mapTo(To to); }
```

### 4. Repository Pattern

- Interfaces defined in `packages/core/lib/src/domain/repositories/`
- Implementations in `packages/core/lib/src/data/repositories/`
- Implementations are bound to their interface in the composition root
- Repository implementations **orchestrate**: they call data sources, delegate all conversion to
  mappers, and expose Domain entities. They are plumbing, not logic.

- **Repositories MUST NOT access raw sources directly**:
  - ❌ No `File`, `stdin`, `Process` or `Platform` in a repository
  - ✅ ALL source access goes through a `*_data_source.dart` class injected into the repository

- **Repositories MUST NOT know data source formats**:
  - ❌ Must NOT work with raw JSON maps or field names
  - ✅ Repositories only work with Domain entities (input/output) and hand strings to mappers

- **Repositories MUST NOT map or create data**:
  - ❌ Must NOT construct entities field by field, nor derive values (timestamps, session keys,
    project keys). The timestamp comes from the use case's `Clock`; the session key from
    `AgentEventEntity.sessionKeyOf`; the project key from `AgentSignalMapper`
  - ✅ Delegate every conversion to a mapper

- **Repositories MUST NOT contain business rules**:
  - ❌ No validation, eligibility, calculation, or policy logic
  - ✅ Skipping an unreadable line while reading a file is data-access plumbing, not a rule
  - **When in doubt, debate it**: if a piece of logic would change because a *business requirement*
    changed (not because a data source changed), it is a business rule and does NOT belong in the
    repository

```dart
// ✅ packages/core/lib/src/data/repositories/event_repository_impl.dart
class EventRepositoryImpl implements EventRepository {
  final FileDataSource _fileDataSource;
  final AgentEventMapper _agentEventMapper;

  @override
  Future<void> append(AgentEventEntity event) async =>
      _fileDataSource.appendLine(fileName, _agentEventMapper.mapTo(event));
}
```

### 5. One Data Source = One Source

A data source is named after and scoped to **the source it owns**, never after a feature or an
aggregate.

- ✅ `FileDataSource` (the data folder on disk: append, read, read backwards, tail with
  `watchLines`, settings and marker files), `StdoutDataSource` (what a hook prints back), `ConfigFileDataSource` (other programs' JSON configuration files:
  read, backed-up atomic write),
  `StdinDataSource` (the process standard input)
- ❌ `EventsDataSource` + `FatigueDataSource`: two names, one folder of line files
- **If the source already has a data source, complement it. Never add a second one for the same
  source.**

### 6. Repositories Aggregate Across Sources

The repository is the **only** place where several sources are composed into one answer.
`AgentSignalRepositoryImpl` composes stdin and the registered adapters; `EventRepositoryImpl` has
exactly one source, which is fine.

- Repositories are named after the **aggregate they serve**, in Domain vocabulary
  (`EventRepository`, `FatigueRepository`), never after a source (`JsonlEventRepository` ❌)
- **Aggregating is not deciding.** "Which agents count for this metric" is a business rule and lives
  in the domain (`MetricRequirement`, `BuildDailyReportsUseCase`), never in a repository
- **Something that stores nothing is not a repository.** The clock and the logger are inward-facing
  interfaces: the domain declares `Clock` and `Logger`, the CLI implements them

### 7. No Data Access from Presentation

CLI commands, app notifiers and the tray view MUST NOT access repositories, data sources, mappers
or adapters.

- ✅ Commands get **use cases** from the composition root and call `execute()`
- ✅ Notifiers get use cases from `app/lib/core/di/use_case_providers.dart`, the only DI file the
  app's Presentation may import (`app/test/architecture_test.dart` fails on any other)
- ✅ If no use case exists for the operation, create one in `domain/use_cases/`

### 8. Live Data

The app reacts to the event file as it grows; nothing polls a metric from the UI.

- `FileDataSource.watchLines` emits every complete line, then each new one. It reads from the last
  known offset on any folder event and every 2 seconds, so late, coalesced or out-of-order macOS
  file events (documented for `FileSystemEntity.watch`) never lose or duplicate a line
- `EventRepository.watch()` maps those lines to events; use cases fold them
  (`WatchWaitingQueueUseCase`, `WatchTodayPaceUseCase`) and emit again on every event and every
  minute, so stale waits drop out with no new event
- The fold (`SessionTracker`) ignores an event older than the last one of its session: async hooks
  can land slightly out of order

## Layer Responsibilities

### Domain Layer (`packages/core/lib/src/domain/`)

**Purpose**: enterprise and application rules: what an event is, what a switch is, how latency and
concurrency are measured, when a result is partial.

**Must contain**:
- Pure Dart entities: `entities/` (`*_entity.dart`)
- Repository interfaces: `repositories/`
- Use cases: `use_cases/`
- Pure metric calculations and folds: `metrics/` (`AttentionMetrics`, `SessionSpan`,
  `DailyReportBuilder`, `SessionTracker`)
- Domain exceptions: `exceptions/` (`sealed` hierarchies)
- Inward-facing interfaces: `clock.dart`, `logger.dart`

**Must NOT contain**:
- `dart:io`, Flutter, or any package other than pure Dart ones
- Agent names or native formats
- File formats or wire names
- Display formatting

### Data Layer (`packages/core/lib/src/data/` and adapter packages)

**Purpose**: reading and writing the data folder and stdin, converting between formats and
entities.

**Must contain**: repository implementations, data sources, DTOs, mappers. Adapter packages are
data-layer code living in their own package.

**Must NOT contain**: business rules, display text, anything from the CLI.

### Presentation Layers (`cli/lib/src/presentation/`, `app/lib/presentation/`)

**Purpose**: CLI: parse arguments, call use cases, print results, set exit codes. App: hold the live
state, turn it into a menu, draw it in the menu bar.

**Must contain**: commands and the report table (CLI); `AttentionNotifier`, `MenuFormatter`,
`TrayView` (app); `SystemClock` and the loggers (both).

**Must NOT contain**: business rules, metric calculations, file access, mappers, providers other
than a notifier's own.

### Display formatting is a Presentation job

Durations as `4m05`, the `*` that marks a partial value, the list of excluded agents under the
table: all built in `ReportTableFormatter`, never in core. The menu's wording and the choice of
glyph are built in `MenuFormatter`, a pure class tested without native code; `TrayView` only draws
a `MenuModel`. Core exposes raw facts (`Duration`, `DataQuality`, `excludedAgents`,
`PaceEntity.switchingFasterThanResuming`).

## Notifier Pattern (Riverpod, app)

Notifiers own the lifecycle of UI state. Their providers are the only providers declared outside
the composition root, because a notifier is a Presentation class, not a dependency anyone else
consumes.

- One notifier per view, named `*Notifier`, extending Riverpod's `Notifier<State>`
- States in `notifiers/states/*_state.dart`, one immutable class (or a `sealed` hierarchy when the
  view has several shapes)
- No event classes: the notifier's public methods are the events
- The provider (`*NotifierProvider`) is declared next to its notifier
- Notifiers depend **only** on use cases, from `core/di/use_case_providers.dart`: `ref.watch` in
  `build()` for use cases the state is derived from, `ref.read` inside action methods
- A failed read keeps the last known state: the menu never shows an error alarm

```dart
// app/lib/presentation/notifiers/attention_notifier.dart
final attentionNotifierProvider =
    NotifierProvider<AttentionNotifier, AttentionState>(AttentionNotifier.new);

class AttentionNotifier extends Notifier<AttentionState> {
  @override
  AttentionState build() {
    final queue = ref
        .watch(watchWaitingQueueUseCaseProvider)            // use case, never a repository
        .execute(param: SessionTracker.defaultStaleAfter)
        .listen((queue) => state = state.withQueue(queue), onError: (_) {});
    ref.onDispose(queue.cancel);
    return const AttentionState();
  }
}
```

The tray is not a widget: `main.dart` listens to `attentionNotifierProvider` on the root container
and hands each state, through `MenuFormatter`, to `TrayView.render`.

## Use Case Pattern

- **One use case = one operation**, a single entry point (`call`)
- **Single input parameter**: a primitive, an entity, or a co-located input class
  (`RecordAgentSignalInput`)
- **Depends only on abstractions**: repository interfaces, `Clock`, `Logger`
- **Returns domain types**
- **Callers use `execute()`**, not `call()`: `execute()` is the instrumented wrapper that logs
  results and errors through the injected `Logger`

```dart
// packages/core/lib/src/domain/use_cases/use_case.dart
abstract class FutureUseCase<Param, Result> {
  FutureUseCase(this._logger);
  Future<Result> execute({required Param param});  // logs result/error, calls call()
  Future<Result> call({required Param param});
}
```

## Error Handling Across Boundaries

- **Inner layers must not reference outer-layer error types.** The domain never catches
  `FileSystemException` or `IOException`.
- **Translate to a domain exception ONLY for failures that are part of a use case's contract**:
  `UnknownAgentException`, `OutOfRangeFatigueException`. Everything else propagates as is.
- **`unswitch ingest` is the exception boundary for hooks**: `IngestCommand` swallows every error and
  `bin/unswitch.dart` exits 0 for `ingest` even on an unexpected crash. A hook must never fail.
- Other commands print a message on stderr and exit non-zero (64 for usage errors, 1 otherwise).

## Composition Roots

Concrete implementations are created and wired in one place per executable. Both roots take the
agent list from `registeredAdapters`.

### CLI: `cli/lib/src/di/injector.dart`

- **Hand-written, no container.** `unswitch ingest` runs on every hook and must start in a few
  milliseconds; it builds only the objects that command needs.

### App: `app/lib/core/di/`, Riverpod (same setup as Stricks)

Riverpod is the container: providers play the role `get_it` registrations play elsewhere, and
classes never know they are provided. One file per kind, in dependency order:

| File | Provides | Who may import it |
| --- | --- | --- |
| `data_source_providers.dart` | `FileDataSource` | `core/di/` only |
| `mapper_providers.dart` | `AgentEventMapper`, the adapter list | `core/di/` only |
| `repository_providers.dart` | Domain repository interfaces, bound to `*RepositoryImpl` | `core/di/` only |
| `use_case_providers.dart` | `*UseCase` | `core/di/` and Presentation |
| `clock_providers.dart`, `logger_providers.dart` | `Clock`, `Logger` | `core/di/` only |

- **Classes stay plain Dart.** No Riverpod import, no `Ref` parameter in core, adapters or the CLI:
  they are pure Dart packages and cannot even depend on Flutter
- **Providers are typed by the abstraction**: `Provider<EventRepository>`, never
  `Provider<EventRepositoryImpl>`
- **Wire with `ref.watch`**, so a test override flows to everything built on it
- **One root container**: `main.dart` creates the `ProviderContainer` and exposes it with
  `UncontrolledProviderScope`

### Rules for both

- **Only a composition root instantiates concretes.** Every other class receives what it needs
  through its constructor and names abstractions only.
- **No business logic in a root**: it is declarative wiring.
- **Wiring order follows the dependency direction**: data sources → mappers → repository
  implementations → use cases → commands or notifiers.

### Enforcement

`app/test/architecture_test.dart` parses every import in `app/lib/` and fails when Presentation
imports `unswitch_core/data.dart`, `adapter.dart`, an adapter package, or anything in `core/di/`
other than `use_case_providers.dart`, or when a provider is declared outside `core/di/` (notifiers
excepted). Domain and Data are pure Dart packages, which the pub resolver already keeps away from
Flutter and Riverpod. When a rule changes, change it in the test and in this document together.

## Framework Independence

- **No `dart:io` in `packages/core/lib/src/domain/`**: the domain must also run in the Flutter app
  and in tests without a filesystem
- ✅ `dart:io` allowed in data sources and in the CLI
- ✅ `package:crypto` allowed in the data layer (`AgentSignalMapper`)
- ❌ Flutter never in `packages/core` or adapters

## Testability Requirements

- **Domain metrics**: tested on fixture event files with fake agents, including a fake agent that
  lacks `human.input` (result must be `partial`)
- **Use cases**: tested with a fixed `Clock`, a silent `Logger` and real repositories on a temporary
  folder, or fakes of the interfaces
- **Adapters**: tested against fixture payloads shaped after the vendor's documentation
- **CLI**: the compiled executable is tested end to end (stdout must stay empty for `ingest`, exit
  code 0 when the data folder is missing or unwritable)
- **Live layer**: tailing tested on real files (partial lines, folder created later); the live use
  cases tested by appending to a temporary file while subscribed
- **App**: `MenuFormatter` tested on states (wording, glyph, no timers); notifiers tested in a
  `ProviderContainer.test` with use case providers overridden (`overrideWithValue`)

## Review Checklist

Before opening a PR, verify:

- [ ] `grep -rniE 'claude|anthropic' packages/core` returns nothing
- [ ] No `import '.../data/...'` in `packages/core/lib/src/domain/`, no `dart:io` there either
- [ ] `data.dart` and adapter packages are imported only by the composition roots and tests
- [ ] App providers live in `app/lib/core/di/`, typed by the abstraction; notifiers depend on use
      cases only; `app/test/architecture_test.dart` passes
- [ ] Repository implementations only call data sources and mappers: no JSON, no entity
      construction, no business rules
- [ ] Every new data source owns exactly one source
- [ ] Mappers and adapters are only used inside repository implementations
- [ ] Every new adapter declares its capabilities and has fixture tests
- [ ] Every new metric declares a `MetricRequirement` and reports `partial` with excluded agents
- [ ] No prompt text, path or code can reach `events.jsonl`
- [ ] `unswitch ingest` still prints nothing and exits 0 on every error
- [ ] Display strings are built in the CLI presentation layer
- [ ] Nothing in the menu bar counts, blinks or times (PRODUCT.md, section 2)
- [ ] `make analyze` is clean and `make test` passes
