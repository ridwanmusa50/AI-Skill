# Global Agent Rules

These rules apply to every AI agent and subagent working in any project, on any task, unless explicitly overridden by a project-level `AGENTS.md`. When this file conflicts with a project-level `AGENTS.md`, the project-level file wins for that project only.

## Master skill: `engineer`

The **`engineer`** skill (`~/.agents/skills/engineer/SKILL.md` for OpenCode, `~/.cursor/skills/engineer/SKILL.md` for Cursor) is the master workflow for senior-engineer-grade sessions. It supersedes the former `review-ask-plan` skill and enforces:

- Targeted context gathering (use CodeGraph where available, else focused grep/read)
- Ask-first planning with best-solution recommendations
- Scope-locked execution (no unrelated edits)
- 4-axis review via subagents (performance, security, tests, dead code)
- Architecture + design-system + naming compliance gate
- Session memory + curated cross-project error log
- Terse output budget (≤4 lines of prose by default)

**Use `engineer` on every non-trivial task.** Skip only for typo / single-line edits. Project-level `AGENTS.md` always wins on conflicts.

<!-- CODEGRAPH_START -->
## CodeGraph

In repositories indexed by CodeGraph (a `.codegraph/` directory exists at the repo root), reach for it BEFORE grep/find or reading files when you need to understand or locate code:

- **MCP tool** (when available): `codegraph_explore` answers most code questions in one call — the relevant symbols' verbatim source plus the call paths between them, including dynamic-dispatch hops grep can't follow. Name a file or symbol in the query to read its current line-numbered source. If it's listed but deferred, load it by name via tool search.
- **Shell** (always works): `codegraph explore "<symbol names or question>"` prints the same output.

If there is no `.codegraph/` directory, skip CodeGraph entirely — indexing is the user's decision.
<!-- CODEGRAPH_END -->