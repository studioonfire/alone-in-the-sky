# Agents are held to the same gates as people

Most of the code is written by agents, so the gates reach into the agent's own loop instead of waiting for CI. `AGENTS.md` holds the rules and exact commands, and `CLAUDE.md` only imports it. A Claude Code `PostToolUse` hook runs the formatter and gdlint on every `.gd` file the agent writes, so it sees a failure on the edit that caused it. Agents check Godot APIs against the stable docs (Context7 `/websites/godotengine_en_stable`) before using them, create scripts so their `.uid` files exist, and never write suppression comments, which a hook rejects anyway. A third-party Godot MCP server is not adopted: none is official and the most popular one has been idle since April 2026.

## Amended 2026-12-10 (gap review)

The per-edit hook only *checks* formatting and lint (it never rewrites the file under the agent, whose next edit would then miss); the agent fixes with `gdscript-formatter --safe`. A `Stop` hook runs the load gate (ADR 0013) and the tests before the agent may finish, so it cannot hand back code that does not compile or breaks a test. It calls the same `tools/hooks/godot-gate.sh --with-tests` as the pre-push hook (ADR 0015), which passes until `project.godot` exists.

## Amended 2026-12-10 (any agent, not one)

The loop is not Claude Code's alone. The checks are the scripts in `tools/agent/`; each agent's own file only registers them: `.claude/settings.json` and `.codex/hooks.json`. The gate is `tools/hooks/godot-gate.sh` everywhere, and no longer passes when there is no project.
