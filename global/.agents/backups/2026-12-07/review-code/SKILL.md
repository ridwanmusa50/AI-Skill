---
name: review-code
description: Reviews code changes (branch diff, uncommitted changes, or given files) for correctness, performance, security, scalability, maintainability, architecture fit, and test coverage, and reports findings grouped by severity (Critical, Medium, Low) with a concrete solution per issue. Read-only — never edits code until the user picks which issues to fix. Use when the user asks to review code, a branch, a diff, or changes before a merge request.
disable-model-invocation: true
---

# review-code

Produce a prioritized review report. **Read-only: never modify files, stage, commit, or push.** Fix only the issue IDs the user selects afterwards.

## Workflow

```
- [ ] 1. Determine scope
- [ ] 2. Load context
- [ ] 3. Review each axis
- [ ] 4. Write report
- [ ] 5. Wait for user selection
```

### 1. Scope
Default: current branch vs its target (`git merge-base HEAD origin/<target>`), plus uncommitted changes. If the target branch is unclear, ask. Use `git diff <base>...HEAD`, `git diff`, and `git log <base>..HEAD --oneline`.

### 2. Context
Read the changed files in full (not just hunks), their direct callers, project `AGENTS.md`/lint config, and `feature.md`/PRD/API spec if they exist (to check behaviour against requirements). Use codegraph if indexed.

### 3. Axes

| Axis | Check |
|---|---|
| Correctness | Logic errors, null handling, race conditions, wrong state transitions, PRD/API-spec mismatch |
| Security | Secrets in code/logs, PII logging, injection, insecure storage, missing auth checks, TLS/cert pinning, deep link/intent validation, unsafe WebView |
| Performance | Work on UI thread, rebuild/re-render storms, N+1 calls, unbounded lists, leaks (undisposed controllers/streams), large images, missing caching |
| Scalability | Hard-coded limits, no pagination, tight coupling, patterns that won't hold for the next feature |
| Maintainability | Architecture/layer violations, duplication, naming, dead code, magic values, missing error mapping |
| Tests | Missing tests for new logic, edge cases, error paths; flaky tests |
| UX/A11y | Missing loading/empty/error states, hard-coded strings, touch targets, semantics |

For security-heavy diffs also suggest running `review-security`; for broad bug hunts, `review-bugbot`.

### 4. Report

```markdown
# Code review — <branch> → <target>
Scope: <n> files, <n> commits | Verdict: <Block / Fix before merge / OK with nits>

## 🔴 Critical (must fix before merge)
### C1. <Title> — `path/file.ext:L10-L24` · <Axis>
**Issue:** <what and why it matters / impact>
**Solution:** <concrete fix; include a short code snippet>

## 🟡 Medium (should fix)
### M1. ...

## 🟢 Low (nice to have)
### L1. ...

## ✅ Good practices noticed
- ...

## Summary
| Severity | Count |
|---|---|
| Critical | n |
| Medium | n |
| Low | n |

Reply with the IDs to fix (e.g. "fix C1, M2").
```

Severity guide:
- **Critical:** crash, data loss, security hole, wrong money/amount, broken requirement, will fail in production.
- **Medium:** performance problem users will notice, missing error/edge handling, architecture violation, missing tests for core logic.
- **Low:** style, naming, minor duplication, small refactors.

### 5. Wait
Stop after the report. When the user selects IDs, fix only those, then show a summary of the changes. Still never commit or push.
