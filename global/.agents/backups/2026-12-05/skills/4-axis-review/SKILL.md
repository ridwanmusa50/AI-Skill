---
name: 4-axis-review
description: >-
  Run a mandatory 4-axis code review (performance, security, tests, dead code)
  before declaring work done. Use after implementing a feature or bug fix, when
  the user asks for /4-axis-review or multi-axis review, or before wrapping up
  non-trivial changes. Reports issues — does not fix unless asked.
---

# 4-axis review

Before declaring work **done**, review the current diff on four axes. Delegate
each axis to its own subagent so the main context stays lean. If subagents
are unavailable, run the four checks yourself sequentially and keep each axis
short.

**Reports only** — do not edit unless the user asks to fix findings.

---

## Delegation — which subagent per axis

Launch **all four subagents in one parallel batch** (a single message with four
Task calls), all **readonly**. Do not use one big subagent for all four axes —
bounded prompts produce focused findings; a combined review drifts into
general commentary.

| Axis | `subagent_type` | Settings |
|------|-----------------|----------|
| Performance | `generalPurpose` | `readonly: true` |
| Security | `generalPurpose` | `readonly: true` |
| Tests | `generalPurpose` | `readonly: true` |
| Dead code | `explore` | thoroughness: "medium" |

Each subagent prompt MUST include, in this order:

1. The exact diff scope (list of changed files, or the branch range) — the
   subagent cannot see the conversation, so never say "this diff"; name the
   files or paste the range.
2. The bounded axis prompt from the table below.
3. The Android/Atlas extras for that axis (when `AGENTS.md` applies).
4. The required return format: findings as `file:line — issue — fix`, or the
   single word `PASS`. Nothing else.

**Do not** map the four axes onto `security-review` or `bugbot` — those are
single-shot, fixed-format reviewers and won't return the four-column report.
Use them only as escalations (below).

### Escalation — specialized agents on top, not instead

Run these **in addition to** the 4-axis batch when the trigger applies:

| Trigger | Add |
|---------|-----|
| Diff touches auth, tokens, credentials, PII, or logging of user data | `security-review` subagent (`/review-security`) |
| Large or risky change about to become a PR | `bugbot` subagent (`/review-bugbot`) |

Report their findings in a separate section after the 4-axis verdict — do not
merge them into the four columns.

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

For this skill subagents **never edit** — `readonly: true` enforces it, and
that is what makes the parallel batch safe. If the user asks for a fix pass
afterwards, the main agent applies fixes itself (or sequences editing
subagents one at a time) so edits cannot collide on the same file.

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

## Escalations (only if security-review / bugbot were run)
- [agent] — [finding summary or "no issues"]
```

Keep the whole report short. No essay — findings only.

---

## Integration

| Skill | Relationship |
|-------|----------------|
| `engineer` | Phase 5 should invoke this skill (or its checklist) before “done” |
| Project `review` | Architecture / plan / Atlas journey check — complementary; run both when finishing a feature |
| `review-security` | Escalation only (see Delegation section) — run on top of the Security axis when the diff touches auth/PII/secrets, or when the user asks for it |
| `review-bugbot` | Escalation only — run on top of the 4-axis batch for large/risky PRs, or when the user asks for it |
