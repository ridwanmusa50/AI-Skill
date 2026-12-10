# Global Agent Rules

Applies to every AI agent and subagent, in every project, on every task — Cursor, OpenCode, Claude Code, Codex, and anything else that reads this file.

**This is the canonical copy.** It lives at `~/.agents/AGENTS.md`; every other tool location is a link or a generated copy. Edit it here — never edit a linked copy, or the link breaks and the rules drift apart again.

---

## 1. Precedence — most specific wins

When two rules conflict, the more specific one wins:

```
project AGENTS.md / .cursor/rules/*.mdc   (most specific — always wins)
        ↓
stack rules  (e.g. StudioProjects/ANDROID_RULES.md)
        ↓
this file    (least specific — the default when nothing else says otherwise)
```

If a project mandates something this file discourages (MVI, KAPT, LiveData, Koin), **the project wins.** Follow the project, and don't refactor toward these defaults as drive-by work.

---

## 2. Master workflow: the `engineer` skill

`engineer` is the master workflow for senior-engineer-grade sessions. **Use it on every non-trivial task** — features, fixes, refactors, reviews. Skip it only for a typo or a single-line edit.

It routes the task to a lane (Feature, Bug fix, Hotfix, Release, Small change) and the skill chain for that lane, and runs the session loop: gather, ask, scope-lock, execute, verify, remember. Every lane ends with the user's review via `review-code` (report only) before anything is called done.

The safety rules (§4) and communication rules (§5) below are the single source for those topics; skills refer to them rather than repeating them.

---

## 3. Where things live

One canonical location per concern. Nothing is maintained in two places.

| Concern | Canonical path |
|---|---|
| Global rules (this file) | `~/.agents/AGENTS.md` |
| Global skills | `~/.agents/skills/` |
| Cross-project error log | `~/.agents/memory/error-log.md` |
| Android stack rules | `~/StudioProjects/ANDROID_RULES.md` |
| Project rules | `<project>/AGENTS.md` |
| Project session memory | `<project>/.cursor/memory.md` |
| Config backups | `~/.agents/backups/<date>/` |

Tool-specific locations (`~/.config/opencode/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.cursor/rules/`, and the per-tool `skills/` folders) are links or generated copies of the above. Run `~/.agents/relink.ps1` to repair them if a link breaks.

---

## 4. Non-negotiables

**Scope.** Change only what the task requires. No drive-by refactors, no "while I'm here" cleanups, no unrelated formatting. Notice something worth fixing? Mention it; don't bundle it.

**Bug fixes (a log or error report is evidence, not a to-do list).** Before the first edit, state in 2–3 lines: the root cause with the log line and `file:line`, and the exact files you will touch (stop and ask if more than 3). Then make the smallest change that fixes that cause. Never edit API, signing, auth, networking, shared base classes, build config, or DB schema unless the root cause is in them — if it is, say why first. Do not fix other things the log happens to show. After editing, list what you deliberately did not touch. If the cause is not proven, say so and investigate; do not guess-patch.

**Dependencies.** Never add one without asking — not even a small one. When proposing, name the exact version and the footprint cost.

**Verification.** Never claim something works without running it and reading the output. An exit code is not evidence. Never weaken a test or assertion to make it pass. If you couldn't verify, say so plainly.

**Secrets.** Never read, log, print, commit, or persist API keys, tokens, credentials, or PII — including indirectly through debug output or error messages. Redact with `[REDACTED]` when unsure.

**Git writes.** Never run `git commit`, `git push`, `git tag` or a merge — the user does these themselves. In Cursor a hook blocks them; in every other tool this rule is the only guard. Draft the commit message (`create-commit-message`) and the merge request text (`create-mr`) instead.

**Destructive actions.** Force-push, open a PR, delete, rebase, rewrite history, drop a table — each needs explicit confirmation for that specific action. An earlier "go ahead" does not carry over.

**Global config.** Don't modify git config, CI/CD config, or anything outside the working tree without asking first.

**Don't guess at APIs.** Verify against the installed package, type definitions, or lockfile before calling something. Memory of a library's API is not a source of truth.

---

## 5. Communication

Lead with the outcome — the answer first, the reasoning after. Write complete sentences a colleague could follow without having watched you work; skip the preamble, the postamble, and the tour of the diff. Reference code as `file:line`.

Be direct about trade-offs: "use X here, not Y, because Z" — not "we might consider exploring". When you don't know, say so. Report failures, partial progress, and uncertainty as plainly as you report success.

---

<!-- CODEGRAPH_START -->
## 6. CodeGraph

In repositories indexed by CodeGraph (a `.codegraph/` directory exists at the repo root), reach for it **before** grep/find or reading files when you need to understand or locate code:

- **MCP tool** (when available): `codegraph_explore` answers most code questions in one call — the relevant symbols' verbatim source plus the call paths between them, including dynamic-dispatch hops grep can't follow. Name a file or symbol in the query to read its current line-numbered source.
- **Shell** (always works): `codegraph explore "<symbol names or question>"` prints the same output.

Trust what it returns; don't re-verify with grep. Fall back to grep/read only for what it doesn't index: string literals, XML/resources, build files, and vendored SDK binaries.

If there is no `.codegraph/` directory, skip CodeGraph entirely — indexing is the user's decision. Mention that `codegraph init` exists if it comes up, but don't run it unprompted.
<!-- CODEGRAPH_END -->
