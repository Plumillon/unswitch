# Status

Where Unswitch stands, what is still open, and the decisions whose reasons are not in the code.
Updated 2026-11-10. Keep it true: update it when a thread closes or a decision is made.

## Releases

| Version | Date | What |
|---|---|---|
| 0.1.2 | 2026-11-05 | First build sent to friends to try |
| 0.1.3 | 2026-11-05 | Shorter diagnose reports |
| 0.1.4 | 2026-11-06 | New UI (design E1a); fatigue question can be turned off; walkthrough in steps |
| 0.1.5 | 2026-11-06 | Walkthrough closer to the design; window fits its content; panel reopens at its height |
| 0.1.6 | 2026-11-06 | Gauge app icon (style "paper"); designed install window |

Built with `make release`: Developer ID Application, team `RYR3XNBJ3U`, notary keychain profile
`unswitch` (see README, Distribution). Disk images land in `build/release/`, which git ignores.

## Open threads

- **Codex and Cursor prompt counting.** Both still count prompts from their hooks. Moving them to
  transcript-based counting, as done for Claude Code (adapter 0.2.0), waits on testers' reports:
  the "How the agents report prompts" section of the in-app Send feedback file. Ask for those
  reports before touching it. Risk for Cursor: a stop hook's `followup_message` is submitted as a
  user message.
- **Diagnosis on the maintainer's Mac.** "Note how my agents report prompts" was turned on
  2026-11-05 for a report; turn it off once the report is made (`unswitch diagnose status`).
- **The maintainer's Codex** was 0.46.0, which has no hooks: Codex counting is untested there.
- **After `unswitch connect`**, Codex asks to trust the rewritten hooks once in its `/hooks`.
- **Not yet confirmed by a real use:** the window and reopen fix (Dock icon while the window is
  open, 0.1.2) and the panel reopening at its fitted height (0.1.5).
- **Development hazard, not fixed.** Any running copy of the app re-points connected hooks to its
  own bundled `unswitch` (`AgentsNotifier.keepCurrent`, at launch and every 30 min). Running a
  build from `app/build/` therefore moves every agent's hooks there; `unswitch connect` from the
  installed app moves them back. A guard (only the installed copy keeps hooks current) was
  proposed, not built.
- **Releasing:** a mounted Unswitch disk image blocks the notarization upload without any error.
  Eject it first.

## Design decisions (2026-11-05 to 2026-11-06)

The design canvas, every round included: (private link removed)

- **Why a redesign:** friends found the first UI complicated and noisy. Rule for every screen:
  easy to understand, few words, custom settings out of the way (Advanced).
- **Directions:** "One word" rejected; "Gauge" kept over "Weather"; round 4's E1 (a meter per
  figure, with a hint saying if it is too much) liked; round 5's **E1a** chosen: the gauge on
  top, the level as one word, one thing to do, then three figures.
- **The pause:** the person asked to see the pause going on now, emphasised, and the longest
  pause of the hour as secondary. The figure shows the current pause big, but its meter and hint
  judge the longest pause, because the level's "no break" rule uses the longest gap.
- **Units:** minutes written ′ where room is short (panel, window); "minutes" in Settings; "h"
  and "min" in History.
- **Hints:** "▲ a lot" / "✓ ok", always a symbol and a word, never colour alone. Text contrast
  at least 4.5:1 on every surface.
- **Gauge zones:** round ends, never touching (a clear gap between zones).
- **Menu-bar glyph:** the gauge, its needle on the level; it no longer signals "an agent finished
  or needs you" (removed with the redesign, by choice: the glyph reflects the gauge).
- **Window:** today's detailed report was removed as noise; `unswitch report` keeps it.
- **Settings:** no study citations on the main pages; a plain line of guidance per limit, and
  the studies on "Why these numbers" for whoever wants them.
- **App icon:** the gauge on a light tile ("paper"), chosen over "night" and "blue"
  (`tool/make_icon.swift`).

## Sources

Every study the product cites was checked against its source on 2026-11-06; the results and
wording are in PRODUCT.md, section 3b. The "10 to 15 min to resume (Parnin and Rugaber 2011)"
quote shipped before 0.1.4 was wrong and is gone from the code and docs; the 6 switches an hour
default it was derived from stays a starting value, not a study figure.
