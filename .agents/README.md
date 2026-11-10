# AI Agents Documentation

This folder contains AI assistant instructions and architecture documentation for the **Unswitch** codebase.

## 📁 Folder Structure

```
.agents/
├── README.md                # This file
├── AI.md                    # Universal AI assistant instructions (stack, conventions)
├── PRODUCT.md               # What the product is and its rules (MUST READ)
├── STATUS.md                # Releases, open threads, design decisions (MUST READ)
└── CLEAN_ARCHITECTURE.md    # Clean Architecture rules and guidelines (MUST READ)
```

## 📚 Documents

### AI.md
Universal instructions for any AI tool (Claude, Gemini, Copilot, Cursor…): the documents to read,
stack at a glance, conventions, and communication standards.

**When to read**: at the start of every session.

### PRODUCT.md
What Unswitch is, who it's for, the vocabulary, the canonical event model, capabilities and
data quality, how each metric is defined, the privacy rules, and what is in and out of scope.

**When to read**: before any feature work or product decision. Mandatory.

### STATUS.md
Where the project stands: releases, open threads (what waits on testers, what is unconfirmed),
and the design decisions with their reasons. Update it when a thread closes or a decision is made.

**When to read**: at the start of every session.

### CLEAN_ARCHITECTURE.md
The architectural contract: SOLID principles, the Dependency Rule, the package split, the adapter
rule, layer responsibilities, repository/mapper/use case patterns, error handling across boundaries,
the composition root, testability, and a review checklist.

**When to read**: before implementing or refactoring anything. Mandatory.

## 📖 Quick Reference

| Document | Purpose | When to use |
|----------|---------|-------------|
| `AI.md` | Universal AI instructions | Every session start |
| `PRODUCT.md` | Product rules and vocabulary | Before any feature work |
| `STATUS.md` | Releases, open threads, decisions | Every session start |
| `CLEAN_ARCHITECTURE.md` | Architecture rules | Before any implementation |

---

**How to build, test and install lives in the project's root `README.md`.** `/CLAUDE.md` only
points Claude Code to `AI.md`.
