---
name: 4-axis-review
description: >-
  Run a mandatory 4-axis code review (performance, security, tests, dead code)
  before declaring work done. Use after implementing a feature or bug fix, when
  the user asks for /4-axis-review or multi-axis review, or before wrapping up
  non-trivial changes. Reports issues — does not fix unless asked.
---

# 4-axis review

Before declaring work **done**, review the current diff on four axes. Prefer
delegating each axis to a subagent so the main context stays lean. If subagents
are unavailable, run the four checks yourself sequentially and keep each axis
short.

**Reports only** — do not edit unless the user asks to fix findings.

---

## When to run

- After a feature / bugfix / refactor is implemented
- When the user asks `/4-axis-review`, “4-axis”, or “multi-axis review”
- Before claiming production-ready or asking for commit/PR

Skip for typo / single-line edits with no behavioral change.

---

## Diff scope

Review **only** the change set for this task (uncommitted diff and/or branch
diff vs base). Do not re-audit the whole codebase.

---

## The four axes

| Axis | Bounded prompt | Report |
|------|----------------|--------|
| **Performance** | Review this diff for hot-path issues: N+1 queries, unnecessary recompositions/re-renders, O(n²) loops, missing pagination, large payloads, sync I/O on main thread. Report `file:line` + fix. Don't edit. | Issues or `PASS` |
| **Security** | Review this diff for: injection, auth bypass, secret leakage, unsanitized input, broken access control, insecure crypto, logging of PII/tokens. Report `file:line` + severity + fix. Don't edit. | Critical / Important / Minor or `PASS` |
| **Tests** | Check new behavior coverage: happy path + one failure/edge case per public function. Note missing tests and the exact test command to run. Use the project's existing test framework and layout. Don't change production code. | Gaps + suggested cases + run command, or `PASS` |
| **Dead code** | Scan this diff for: unused imports, unused variables, unused private functions, leftover debug prints, commented-out blocks. Report `file:line` + whether safe to remove. Don't edit. | List or `PASS` |

### Sequence rule

Never let two subagents edit the same file concurrently. For this skill they
should **not edit at all** — report only. If a later fix pass is requested,
sequence edits so they cannot collide.

### Android / Atlas extras (when `AGENTS.md` applies)

Fold into the relevant axis (do not invent a fifth column):

- **Performance:** main-thread disk/network; unbounded list loads; missing `Dispatchers.IO` for UseCases that hit the network
- **Security:** no secrets in logs; `FLAG_SECURE` on sensitive screens when applicable
- **Tests:** ViewModel (MockK + `StateFlow`) and UseCase (`CallResult` → sealed) patterns from `AGENTS.md`
- **Dead code:** unused Koin bindings introduced by the change; leftover TODO stubs that are now dead

---

## Output format

```markdown
# 4-axis review

**Scope:** [files or branch range]

## Performance
- PASS | [file:line] — issue — suggested fix

## Security
- PASS | [Critical|Important|Minor] [file:line] — issue — suggested fix

## Tests
- PASS | Missing: … | Run: `…`

## Dead code
- PASS | [file:line] — safe to remove? yes/no

## Verdict
Ship / Fix first (list blockers)
```

Keep the whole report short. No essay — findings only.

---

## Integration

| Skill | Relationship |
|-------|----------------|
| `engineer` | Phase 5 should invoke this skill (or its checklist) before “done” |
| Project `review` | Architecture / plan / Atlas journey check — complementary; run both when finishing a feature |
| `review-security` | Overlaps Security axis; prefer this skill’s Security column for diff-scoped review unless user asks for Bugbot/security subagent specifically |
