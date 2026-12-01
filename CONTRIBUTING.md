# Contributing to Unswitch

Thank you for helping. Unswitch is a wellbeing tool: every change must keep it calm, private and
honest. Read these first:

- [.agents/PRODUCT.md](.agents/PRODUCT.md): what Unswitch does and the rules it follows (privacy,
  calm design, the sources behind every number).
- [.agents/CLEAN_ARCHITECTURE.md](.agents/CLEAN_ARCHITECTURE.md): how the code is organised.
- [README.md](README.md): how to build, test and install.

## Rules that matter most

- **No network calls**, ever, and never store or send prompt text, transcripts, file paths or code.
- **Built for Claude Code, open to others.** Unswitch is built and used with Claude Code. The Codex
  and Cursor adapters are written from their official docs but untested in real use: changes that
  touch agents keep them working, and reports from their users are the most useful help. What an
  agent cannot do is declared as a missing capability, never skipped silently.
- **Only adapters know about agents.** `packages/core` names no agent (`make check-core`).
- **No invented facts.** A number shown to people comes with a study that supports it, worded as
  the study says.
- **Calm by design.** No counters, timers, badges, sounds or red in the menu bar.

## Before you open a pull request

```bash
make get
make analyze   # must report no issues
make test      # must pass
make check-core
```

Keep pull requests focused, follow the surrounding code's style, and update the README or
`.agents/` documents in the same pull request when behaviour changes.

## Reporting bugs

Open an issue with the template. To help with counting problems, the app's **Send feedback**
creates a report file: it holds versions, connected agents and figures, never a prompt. Read it
before attaching it.

Security problems: see [SECURITY.md](SECURITY.md), not a public issue.

## License

By contributing, you agree that your contribution is licensed under the
[GNU General Public License v3.0](LICENSE), the license of this project.
