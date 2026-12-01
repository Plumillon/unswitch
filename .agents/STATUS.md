# Status

Where Unswitch stands, what is still open, and the decisions whose reasons are not in the code.
Updated 2026-11-10. Keep it true: update it when a thread closes or a decision is made.

## Releases

| Version | Date | What |
|---|---|---|
| 0.1.2 | 2026-11-05 | First build sent to testers |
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

## Open source and money (decided 2026-12-01)

- **License: GPL-3.0.** Chosen over MIT (a closed copy could compete) and source-available
  licenses (not open source). Copies must stay open; paid parts can live in a separate private
  repository. All dependencies are MIT, BSD or Apache-2.0 (checked 2026-12-01); Manrope is OFL.
- **Why open:** the code is easy to copy (an AI could rebuild it fast); trust in the privacy
  promise, kept agents up to date and audience are what a copy cannot take. Open code makes the
  "no network" promise checkable.
- **Money, in order:** GitHub Sponsors from the start (profile submitted 2026-12-01, pending GitHub's
  review; `.github/FUNDING.yml` added); later an open-core paid part in a private
  repository (personal insights from the user's own history, actions such as Focus modes, and
  thresholds tuned from Unswitch's own opt-in study of developers running agents). Not decided:
  prices, the study's design. Never sell or monetise user data.
- **Homebrew:** own tap `Plumillon/homebrew-tap` (the official catalogue needs 75 stars, 30 forks,
  30 watchers). Update its cask after each release (README, Distribution).
- **Mac App Store: not pursued.** Its sandbox rules (guidelines 2.4.5(i), 2.5.2) conflict with
  writing agents' hooks and reading transcripts.
- **Public since 2026-12-01** at https://github.com/Plumillon/unswitch, with release v0.1.6 and
  private vulnerability reporting on. The repository was recreated before going public, so its
  history holds no private link; a local backup of the old history exists on the maintainer's Mac.
- **Before the repository went public:** history scanned for secrets (none: the only hit is a
  fake key in a test fixture), personal wording removed, private links marked private.

## Design decisions (2026-11-05 to 2026-11-06)

The design went through six rounds on a private canvas before the choice below.

- **Why a redesign:** testers found the first UI complicated and noisy. Rule for every screen:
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
