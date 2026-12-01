# Product Rules: Unswitch

Canonical description of **what Unswitch does and why**. Every change must comply with it.
When code and this document disagree, raise it; don't silently pick one.

> The full product spec, with its evidence and sources, is private to the maintainer
> ((private link removed)). This document holds the rules the code must
> follow. Source of truth for each rule: the files referenced in its section.

## 1. What Unswitch is

Running several AI agents in parallel is tiring because the person, not the agents, becomes the
bottleneck. Unswitch is a **wellbeing tool**: it helps one person slow down across all their
agents, without running or controlling any agent itself.

It is **not** a productivity tracker or a stats dashboard. Showing raw numbers live would add one
more thing competing for attention, the opposite of the goal.

**Core loop**: an agent finishes or needs a decision → the menu-bar glyph quietly changes → the
person looks when they choose → the menu says how their pace compares with what studies found,
never which session to switch to.

### Who it's for
An individual developer who runs several AI agents a day and pays for their own tools.

### Positioning rules
- **We schedule the human, never the agents.** No launching, stopping, prompting or controlling an
  agent.
- **Slowing down is the outcome.** Response latency is not something to push down; agents can wait.
- **One place across all agents.** Every feature is agent-agnostic; agent support comes through
  adapters.
- **Local first.** No data leaves the machine.
- **Wellness, not medicine.** No wording that diagnoses or treats a condition. The regulatory limits
  of health wording have not been checked yet: check them before any marketing copy.

## 2. Calm by design

Evidence (sources in the spec): no signal at all raised anxiety in a two-week study, while
predictable, low-key delivery helped (Fitz et al., Computers in Human Behavior, 2019); immediate
interruptions raise stress and frustration (Mark, Gudith, Klocke, CHI 2008; Iqbal and Bailey, CHI
2008); a supervision dashboard made some users feel "dumber" (Long et al., ParallelPilot, 2026).

| Element | Rule | Source |
|---|---|---|
| Glyph click | The level at a glance (redesigned 2026-11-06): the level view (gauge, word, one action, three figures) in a panel under the glyph, the evening fatigue question on top, ⋯ for Open Unswitch, Record fatigue, Settings, Send feedback, Quit. Closed by clicking elsewhere or on the glyph again. Right-click opens the menu, and closes the panel | `GlanceView`, `LevelView`, `MainFlutterWindow.swift` |
| Menu-bar glyph | The gauge (redesigned 2026-11-06): its needle on calm, busy or overloaded, the overloaded end of the arc bold, no needle while too early. Template image, so it follows the system tint. No number, no colour, no badge, no animation | `app/assets/tray/`, `tool/make_tray_icons.swift`, `MenuFormatter` |
| Waiting sessions | **Never listed** (menu or dashboard), decided 2026-10-27: a list of what is ready invites switching, the opposite of the product. Only the glyph says something is ready | `MenuFormatter`, `NowView` |
| Menu, pace section | Shown only in the menu. Before 30 min of activity: "Too early to tell". A figure that crosses a study reference comes with the study and a permission line ("Slower is fine: agents can wait") | `MenuFormatter._pace` |
| Prompts sent today | A plain count in the pace section ("12 prompts sent today"), in Today and in `unswitch report`, with no study reference: the person asked for it (2026-10-31). Only prompts the person typed: an agent's own turns (Claude Code `source` other than `user`, Codex subagents) are not counted | `MenuFormatter._prompts`, `DailyReportBuilder` |
| Decisions asked today | A plain count in the pace section ("4 decisions asked today"), with no study reference. The one figure shown without one: the person chose it (2026-10-26), knowing no study gives it a reference point | `MenuFormatter._decisions` |
| Never | Pop-ups, sounds, live counters, timers, streaks, scores, red. The only messages are the overload warning in the chat and its system notification (section 3b), at most once an hour | review checklist |

Agents that cannot be followed (no `human.input`) are named in the menu ("Not followed: …") rather
than silently left out.

## 3. Pace indicators and their references

Source: `PaceEntity` and `PaceReference` in `packages/core/lib/src/domain/entities/pace_entity.dart`.

| Indicator | Shown as | Reference | What the reference is, and is not |
|---|---|---|---|
| Switches per hour, today | "7 switches an hour, about one every 8 min" | After an email or chat alert, people took 11 to 17 min on average to get back to where they were, with a wide spread (Iqbal and Horvitz, CHI 2007). Flagged when the average time between switches is under 10 min (below both averages, so it errs towards not flagging) | Our inference: switching faster than that leaves each task less time than resuming takes. The study did not measure AI agents. Corrected 2026-11-06: this row cited Parnin and Rugaber 2011 for "10 to 15 min", which that paper does not say (it found only 1 in 10 programming sessions resumed within a minute) |
| Sessions open now | "4 sessions open" | 3 concurrent sessions was the most common setup among 14 developers (Long et al., ParallelPilot, 2026). Mentioned when more than 3 are open | What is usual, not what is healthy: no study we know of sets a safe number |
| Prompts sent today | "12 prompts sent today" | None | A count of `human.input`, shown plainly by choice (section 2) |
| Decisions asked today | "4 decisions asked today" | None | A count of `agent.needs_input`, shown plainly by choice (section 2) |

A session is **open** from its first event until `session.end`, unless silent for 12 hours (its
agent most likely exited without reporting the end).

## 3b. Live load indicator, chat warning, history

Decided with the person on 2026-10-27, from the research summarized below. Defaults are "informed
by" studies, never "validated": no study gives a harm threshold for switches per hour, concurrent
agent sessions or decisions per hour. Source: `LoadAssessor`, `LoadSettingsEntity`.

| Level | Rule (defaults, all editable in Settings) |
|---|---|
| Steady (shown "Calm") | none of the below |
| Stretched (shown "Busy") | more than 6 switches an hour; or no 5-minute gap between prompts over the whole 60-min window; or more than 4 sessions open |
| Overloaded | 30 or more switches an hour; or two stretched signals at once |

- Measured over the last 60 minutes, and only after 20 minutes of activity (before that: steady,
  "too early").
- References, each checked against its source on 2026-11-06: after an email or chat alert,
  getting back to where one was took 11 to 17 min on average (Iqbal and Horvitz 2007,
  doi:10.1145/1240624.1240730); only 1 in 10 programming sessions resumed within a minute of an
  interruption (Parnin and Rugaber 2011, doi:10.1007/s11219-010-9104-9); after only 20 min of work
  interrupted every 2 min, people reported more stress, frustration and workload (Mark, Gudith,
  Klocke 2008, doi:10.1145/1357054.1357072; measured once, not a rising curve); HSE advises short,
  frequent breaks, "for example 5 to 10 minutes every hour", and says there is no legal rule
  (hse.gov.uk/msd/dse/work-routine.htm); micro-breaks slightly reduce fatigue, d = .35 (Albulescu
  et al. 2022, doi:10.1371/journal.pone.0272460); short-term memory holds about 4 chunks, 3 to 5
  (Cowan 2001, doi:10.1017/S0140525X01003922).
- Left out of the level: decisions per hour (decision fatigue failed two large replications:
  Hagger et al. 2016, Vohs et al. 2021), response latency, self-reported fatigue.
- A "break" is a gap without a typed prompt: reading an agent's output that long counts.

**Reading the level (redesigned 2026-11-06, design round 6 "E1a").** Testers found the first
screens noisy. Now one view, in the panel under the glyph and larger in the window's Last hour
tab (`LevelView`, `LevelFormatter`):
- a gauge in three zones, calm to overloaded, its needle on the level; no needle and every zone
  faint while it is too early ("Ready in 12′");
- the level as one word: Calm, Busy, Overloaded (the domain keeps steady, stretched, overloaded);
- one thing to do, always: "Nothing to do. Keep going.", "Finish one thing first.", "Stop for 5′,
  then pick one.";
- three figures, each with a meter that marks its limits and a hint, "▲ a lot" or "✓ ok" (symbol
  and word, never colour alone): switches an hour, the pause, sessions open. The pause shows the
  one going on now (time since the last typed prompt, `LoadEntity.sinceLastPrompt`), emphasised,
  with the longest of the window beside it; its meter and hint judge the longest, since that is
  what the rule uses. Minutes are written ′ where room is short; Settings say "minutes", History
  "h" and "min".
- The studies are not on this view: Settings › Advanced › Why these numbers holds them, worded
  as their sources say.

**Chat warning.** Only when overloaded, only as the person submits a prompt (a breakpoint), at most
once per 60 minutes (cooldown editable), and only in agents that can show a message to the person
directly, never through the model:

| Agent | Channel | Status |
|---|---|---|
| Claude Code | `systemMessage` on `UserPromptSubmit` | built |
| Codex CLI | `systemMessage` on `UserPromptSubmit` | built |
| Gemini CLI | `systemMessage` on `BeforeAgent` | when its adapter is built |
| Copilot CLI | `{"type":"progress"}` timeline line | when its adapter is built |
| OpenCode | `client.tui.showToast` from its plugin, at turn end | when its adapter is built |
| Cursor | `user_message` only shows when a prompt is blocked: notification only | built |
| Devin Local, Cline | none documented: notification only (decided) | |

**System notification (decided 2026-10-27).** The chat line alone was too discreet (Claude Code shows
a hook's message as a small grey line). Each warning is also shown as a macOS notification by the
app, the only channel for agents that cannot show one in their chat (Cursor), on by default, switchable in Settings ("Also show a macOS notification").
`unswitch ingest` records each shown warning in `~/.unswitch/warnings.jsonl` (time, kind, session,
nothing else); the app watches it. Banners leave after a few seconds: for one that stays until
dismissed, set Unswitch to "Alerts" in System Settings › Notifications.

Wording: what was seen, what the studies say, then "Slower is fine: agents can wait." Built in the
presentation layer (`LoadFormatter`); each adapter only wraps it in its agent's output format
(`AgentAdapter.warningOutput`).

**Menu bar.** The glyph is the gauge, small and monochrome (a template image): its needle on
calm, busy or overloaded, the overloaded end of the arc bold, no needle while too early. It moves,
never counts. A left click opens the panel (the level view, the evening fatigue question, ⋯ for
the rest); a right click opens a menu of ways in only (Open, History, Settings, Send feedback,
Open at login, Quit), no figures.

**Window.** Last hour and History side by side, Settings behind the gear, Send feedback from
Settings or the panel's ⋯. Today's detailed report left the window in the redesign (noise); the
`unswitch report` command keeps it.

**History (window, History tab).** A deliberate exception to "no charts": it looks back, never
live, and answers one question, how much time was spent overloaded. Replayed from recorded events
every 5 minutes with the current rules; idle time is left out. Two figures (time overloaded,
longest overloaded stretch and its day), one bar per day split into calm, busy and overloaded
(scaled to the busiest day), the day's fatigue as 1 to 5 dots, a legend and a table view; 7 or 30
days. One blue hue by level, validated light and dark; never status colours, never red, no streaks
or scores.

**Settings (window).** A short page: warnings (chat, notification, a test), agents, the daily
fatigue question and recording a day, open at login, and Advanced. Switches save at once. Advanced
holds every number above with one line of what it does, saved together; an invalid set
(overloaded not above busy, a zero, a break or quiet start outside the window) is refused, and
"Restore defaults" resets them. Stored in `~/.unswitch/settings.json` (only changed keys need to
be there).

## 4. Vocabulary

| Term | Meaning |
|---|---|
| **Agent** | A tool that runs AI sessions (`claude-code` today). Named in kebab-case |
| **Adapter** | The package that translates one agent's native events into canonical events |
| **Session** | One agent conversation, identified by the agent's native session id |
| **Session key** | `<agent>:<native session id>`, unique across agents |
| **Canonical event** | One of the five events below, the only events core knows |
| **Capability** | A canonical event an adapter is able to emit |
| **Active agent** | An agent with at least one event in the period |
| **Complete / partial** | Whether every active agent could contribute to a metric (section 5) |
| **Switch** | A `human.input` in a different session than the previous `human.input` |
| **Project** | A short one-way hash of the session's working directory |

## 5. Canonical events and the record format

| Canonical event | Meaning | Claude Code source |
|---|---|---|
| `session.start` | Agent session began | `SessionStart` (every `source`: startup, resume, clear, compact, fork) |
| `session.end` | Agent session ended | `SessionEnd` |
| `human.input` | The person sent a prompt to this session, typed, queued during a turn or from Remote Control | A transcript line labelled `origin.kind` = `human`, or a `queued_command` attachment so labelled (a message slipped into a running turn), at its own time, read when any hook of the session runs (adapter 0.2.0, 2026-11-05; replayed on 840 transcripts: 4,272 of 4,272 human messages counted, 0 of 2,460 automatic ones) |
| `agent.needs_input` | Agent waits for a decision or permission | `Notification` with `notification_type` in `permission_prompt`, `elicitation_dialog`, `elicitation_url_dialog`, `agent_needs_input` |
| `agent.done` | Agent finished its turn | `Stop` |
| `agent.working` | Agent works again after asking for a decision: the person answered outside a typed prompt | `PostToolUse` or `PostToolUseFailure`, recorded only when a decision was pending in that session |

Source: `packages/adapters/claude_code/lib/src/claude_code_adapter.dart`.

Deliberately not mapped, for Claude Code:
- `UserPromptSubmit` itself: it fires for turns Claude Code starts on its own (task
  notifications, `/loop`, messages from other sessions) with nothing to tell them from the
  person's, and not for messages queued during a turn (checked 2026-11-05). It is only the moment
  a warning may be shown; it is never stored. Known limit: a warning can therefore show at the
  start of an automatic turn.
- Transcript lines labelled `task-notification`, `peer` or anything but `human`, tool results,
  meta lines and summaries.
- History before an upgrade: a transcript is read from where it stood when Unswitch first saw it;
  prompts recorded by adapter 0.1.0 (from the hook) include automatic turns.
- `Notification` `idle_prompt`: a reminder of a wait `Stop` already recorded; counting it would
  double the latency samples.
- Other notification types (`auth_success`, `agent_completed`, `quota_*`, …): no decision pending.

One record per line in `events.jsonl` (source: `AgentEventMapper`):

```json
{"ts":"2026-10-26T12:45:50.418Z","event":"human.input","agent":"claude-code","session_key":"claude-code:abc123","project":"e469745da9d43d26","adapter_version":"0.1.0","schema_version":1}
```

- `ts`: ISO 8601 UTC, millisecond precision, set when `unswitch ingest` runs
- `project`: first 16 hex characters of SHA-256 of the working directory, `unknown` when absent
- `schema_version`: `1`. Any change to the record shape bumps it

`unswitch fatigue` writes to `fatigue.jsonl`: `{"ts":…,"score":3,"schema_version":1}`.

## 6. Privacy rules

- **Never store or send** prompt text, transcript content, assistant messages, notification
  messages, tool inputs or outputs, file paths or code. Adapters do not even read those fields,
  with one exception (decided 2026-11-05): for Claude Code, each new transcript line is decoded in
  memory to read who sent it (`origin.kind`), when and in which session. Its hooks cannot tell the
  person's prompts from turns Claude Code starts itself, and miss messages queued during a turn
  (checked 2026-11-05: in one session, 72 of 78 automatic turns had been counted as prompts). The
  onboarding says so: "it never stores or sends your prompts: it only checks who sent each one".
- The working directory is hashed before it leaves the data layer.
- **Everything stays on the machine.** No network calls, no accounts, no telemetry.
- Known limit: an unsalted hash of a common path can be guessed by hashing candidate paths. It
  identifies a project across sessions without storing the path; it is not anonymization.

## 7. Capabilities and data quality

Each adapter declares the canonical events it can emit. Each metric declares what it needs from an
agent (`MetricRequirement` in `packages/core/lib/src/domain/metrics/attention_metrics.dart`).

- **complete**: every active agent in the period meets the requirement.
- **partial**: at least one active agent does not. The value is computed **without** those agents
  and shown with a partial flag and the list of agents left out.
- An active agent with no registered adapter counts as emitting nothing.
- **Never silently compute a cross-agent metric from incomplete inputs.**

## 8. Waiting sessions

Source: `SessionTracker`, `WatchWaitingQueueUseCase`.

- A session **waits** after `agent.needs_input` or `agent.done`, until the next `human.input` or
  `session.start` in it, and disappears at `session.end`.
- When several prompts are unanswered, the latest one gives the reason and the time.
- A wait older than 12 hours is dropped (same rule as open sessions).
- Waits can only be followed for agents that emit `human.input` and one of `agent.needs_input` /
  `agent.done`; others are named as not followed.
- `agent.working` also ends a wait: approving a permission in the terminal fires no hook of its own,
  but the tool that then runs fires `PostToolUse`.
- `unswitch ingest` keeps one empty marker file per session with a decision pending
  (`~/.unswitch/pending/`, named by a hash of the session key). `agent.working` is recorded only when
  that marker exists, so the event file grows by one line per answered decision, not one per tool
  call.

## 9. Metrics

All metrics are computed per local calendar day, over all agents, with a per-agent breakdown.
Source: `AttentionMetrics`, `SessionSpan`, `BuildDailyReportsUseCase`.

| Metric | Definition | Requires from an agent |
|---|---|---|
| **Switches per hour** | Count of `human.input` whose session differs from the previous `human.input` of the day, divided by active hours. Per agent: switches *into* that agent's sessions, over the same active hours | `human.input` |
| **Response latency** | For each `agent.done` in session X, time until the next `human.input` in X; for each `agent.needs_input`, time until the next `human.input` or `agent.working` in X, whichever comes first. Median and 90th percentile (nearest rank). Prompts never answered that day are left out | `human.input`, and `agent.needs_input` or `agent.done` |
| **Concurrent sessions** | Sessions open in the same fixed 10-minute window: max, and average over windows with at least one open session. Open has the same meaning as in the menu (section 3): until `session.end`, or 12 hours after the last event, never later than now. A session opened on an earlier day counts, clipped to the day | `session.start` and `session.end` |
| **Decisions** | Count of `agent.needs_input`: the agent was blocked on the person (permission, question, MCP input request) | `agent.needs_input` |
| **Finished** | Count of `agent.done`: the agent finished its turn | `agent.done` |
| **Fatigue** | The day's last recorded score (check-in, the Fatigue tile, Settings, or `unswitch fatigue`), blank if none | (none) |

Definitions the brief left open, decided here:
- **Active time is not open time.** For active time, a session spans from its first to its last
  event of the day; a session silent all day adds nothing. Open sessions (for concurrency) count
  until they end, because a session waiting on the person still holds their attention, but idle
  time must not dilute switches per hour.
- **Active hours** = number of 10-minute windows (counted from the Unix epoch) touched by at least
  one session's active span, × 10 minutes. For switches per hour, only sessions of agents that meet the
  requirement count, so numerator and denominator cover the same agents.
- **The first `human.input` of the day** is not a switch.

Known measurement limits:
- A decision answered in a dialog ends when the tool starts working (`PostToolUse`), which is after
  the answer by the tool's run time. An agent without `agent.working` measures decisions to the next
  typed prompt.
- A day boundary cuts a session's active span at midnight.

## 10. Scope

### Built
- `unswitch connect` / `disconnect`: hooks written into each agent's own configuration, effective
  in sessions already running (no restart). Replaces the Claude Code plugin, which only loads at
  session start. Finds default configurations, launcher profiles (Orca) and folders added by hand;
  the app does it in one click and keeps it current (repair, never move)
- `unswitch ingest`, `unswitch fatigue`, `unswitch report [--days N] [--by-agent]`. The report is a
  research tool for measuring a baseline, not the product's face
- The menu-bar app: calm glyph, live load, today's pace with its references (sections 2, 3, 3b)
- macOS; Claude Code, Codex CLI and Cursor adapters; agent-agnostic core
- First-run walkthrough (redone 2026-11-06), one step at a time with Back: welcome and the privacy
  promise; connect the agents found; allow notifications (or not now); how to read it on an example
  card (four short notes); last choices (the daily fatigue question, open at login, an optional
  test warning). App icon, release script
  (Developer ID signing, notarization, DMG)
- End-of-day check-in in the app (decided 2026-11-02): "How tired do you feel right now?", 1 (fresh)
  to 5 (exhausted), at the top of the panel and the Last hour tab, once a day from 17:00 (a convention,
  not a study figure) once the person was active, until answered or "Not now". The person can turn
  it off (Settings, or the walkthrough's last step: `fatigue_check_in` in `settings.json`). Self-report stays
  the source: Unswitch cannot infer fatigue from prompt timing, and keystroke data is ruled out
  (privacy). Known limit: self-reports can miss fatigue (Purto et al., Frontiers in
  Neuroergonomics, 2024: Samn-Perelli and a reaction-time test did not correlate, r = -0.03)
- Fatigue by hand, any time (decided 2026-11-02): the Fatigue tile in Today and Settings open the
  last 7 days, one click per score; `unswitch fatigue 3 --day 2026-10-30`. A day's score is its last
  one recorded; a past day is stored at its last second; days to come are refused

### Next, from the spec
Resume note (one line typed by the person when leaving a task), focus blocks. Later: use behaviour
to choose when to ask about fatigue, and compare the answers with the person's own patterns.

### Later
Windows (`%USERPROFILE%\.unswitch\`, never under AppData), more adapters, an MCP server.

## 10b. Where agent configurations live (discovery)

Hooks live in each agent's user configuration, so every session using it reports to Unswitch,
whatever launched it. Only tools that give the agent another configuration folder need a search
pattern. Checked on 2026-10-27 from official docs and source; sources: `ClaudeCodeConnector`,
`CodexConnector`. Cursor keeps one user file, `~/.cursor/hooks.json` (`CursorConnector`).

| Tool | Agent | Folder | Status | Source |
|---|---|---|---|---|
| Orca | Claude Code | `~/Library/Application Support/orca/claude-profiles/*/home` | searched | stablyai/orca `src/main/claude-accounts/claude-profile-paths.ts` |
| Aperant | Claude Code | `~/.claude-profiles/*` | searched | AndyMik90/Aperant `apps/desktop/src/main/claude-profile/profile-utils.ts` |
| CCS | Claude Code | `~/.ccs/instances/*` (settings often a link to `~/.claude`) | searched | docs.ccs.kaitran.ca, Claude accounts |
| (habit) | Claude Code | `~/.claude-*` with `settings.json` or `.claude.json` | searched | mentioned by cmux and Agent Deck sources |
| Agent Deck | Claude Code, Codex | any `config_dir` in `~/.config/agent-deck/config.toml` | add by hand for now | asheshgoplani/agent-deck README |
| Orca | Codex | `~/Library/Application Support/orca/codex-accounts/*/home` | searched | stablyai/orca `codex-managed-home-path.ts` |
| t3code | Codex | `~/.t3/userdata/providers/codex/*/shadow` (links to `~/.codex`) | covered by `~/.codex` | pingdotgg/t3code `CodexManagedHome.ts` |
| Conductor, Claude Squad, Vibe Kanban, Jean, Sculptor (local) | | the agent's default folder | nothing needed | conductor.build FAQ; projects' READMEs and docs |

Unknown launchers are covered by "Add" in Settings (or `--config-dir`), remembered from then on.

## 11. Not in the product

No notifications, sounds or pop-ups other than the overload warning (in the chat where possible,
and as one macOS notification, section 3b); no live counters, timers, streaks or scores; no network calls, no accounts, no AI summaries,
no team or manager views. Charts only in History (section 3b). Rule for every new idea: if it does not make
the person's day less tiring, it waits.
