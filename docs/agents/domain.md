# Domain Docs

How the engineering skills consume this repo's domain documentation.

Layout: **single-context** — one `CONTEXT.md` + `docs/adr/` at the repo root.

## Before exploring, read these

- **`CONTEXT.md`** at the repo root — the glossary of domain words.
- **`docs/adr/`** — read the ADRs that touch the area you are about to work in.
- **`docs/guides/`** — the guide for the area (layout, lifecycle, tooling).

If any of these files don't exist yet, proceed silently. `/domain-modeling` and
`/grill-with-docs` create them lazily when a term or decision is resolved.

## File structure

```text
/
├── CONTEXT.md
├── AGENTS.md            agent rules; CLAUDE.md imports it
├── docs/
│   ├── adr/             NNNN-sentence-title.md
│   ├── guides/          how things work here, each ends with "History and gotchas"
│   ├── research/        dated source notes behind the ADRs (not rules)
│   └── superpowers/     specs/ and plans/
└── (Godot project at the repo root: project.godot, src/app/, src/shared/, src/features/)
```

## Use the glossary's vocabulary

When your output names a domain concept (an issue title, a test name, a
hypothesis), use the term as `CONTEXT.md` defines it. Don't drift to synonyms the
glossary lists under _Avoid_. A missing term is a signal: either you are inventing
language the project doesn't use, or there is a real gap to record with
`/domain-modeling`.

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly:

> _Contradicts ADR-0007 — but worth reopening because…_
