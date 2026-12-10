---
name: review-code
description: Reviews code changes for correctness, performance, security, scalability, maintainability, architecture fit, and test coverage, and reports findings grouped by severity (Critical, Medium, Low) with a concrete solution per issue. Asks first which base to compare against (uncommitted work on the current branch, develop, release, main, or another branch) and does not review until that choice is made. Read-only — never edits code until the user picks which issues to fix. Use when the user asks to review code, a branch, a diff, or changes before a merge request.
disable-model-invocation: true
---

# review-code

Produce a prioritized review report. **Read-only: never modify files, stage, commit, or push.** Fix only the issue IDs the user selects afterwards.

## Workflow

```
- [ ] 1. Ask which base to compare
- [ ] 2. Load that diff
- [ ] 3. Load context
- [ ] 4. Review each axis
- [ ] 5. Write report
- [ ] 6. Wait for user selection
```

### 1. Ask which base to compare

Do this before any review. Do not diff files, read the change set, or score findings until the user answers.

The only lookup before the question is what exists, so the options are real:

- `git branch --show-current`
- `git status --porcelain`
- `git branch -a`

Ask one question: which base should this review compare the current code against? List only options that exist, and mark one `(Recommended)` with the reason. Always include "before commit" when the working tree is dirty. Include a branch option only when that branch exists locally or on `origin`.

| Option | Offer when | What it reviews |
|---|---|---|
| Before commit | Uncommitted or untracked files on the current branch | Staged, unstaged, and untracked work. Not the commits already on the branch. |
| `develop` | `develop` exists and is not the current branch | Commits on the current branch since it diverged from `develop`. |
| `release` | `release` or `release/*` exists and is not the current branch | Commits on the current branch since it diverged from that release branch. If several `release/*` branches exist, list them. |
| `main` | `main` or `master` exists and is not the current branch | Commits on the current branch since it diverged from `main` (or `master`). |
| Another branch | Always, as a free-text choice | The branch the user names. If it does not exist, say so and ask again. |

Skip the question only when the user already named the base in the same request (for example "review against develop" or "review what I have not committed").

Recommended mark:

- Dirty working tree, and they did not name a base → **Before commit**.
- Clean feature branch → the branch this repo merges into (`develop` when it exists, otherwise `main`).

Stop after the question. The next step starts only after they choose.

### 2. Load that diff

Use the choice from step 1. Prefer `origin/<base>` when that remote branch exists, otherwise the local branch.

| Choice | Commands |
|---|---|
| Before commit | `git diff`, `git diff --cached`, and untracked files from `git status --porcelain` |
| A branch | `git diff <base>...HEAD` and `git log <base>..HEAD --oneline` |

A branch review does not include uncommitted files. Say that in the report when the working tree is dirty. Do not mix the two unless the user asked for both.

### 3. Context
Read the changed files in full (not just hunks), their direct callers, project `AGENTS.md`/lint config, and `feature.md`/PRD/API spec if they exist (to check behaviour against requirements). Use codegraph if indexed.

### 4. Axes

| Axis | Check |
|---|---|
| Correctness | Logic errors, null handling, race conditions, wrong state transitions, PRD/API-spec mismatch |
| Security | Secrets in code/logs, PII logging, injection, insecure storage, missing auth checks, TLS/cert pinning, deep link/intent validation, unsafe WebView |
| Performance | Work on UI thread, rebuild/re-render storms, N+1 calls, unbounded lists, leaks (undisposed controllers/streams), large images, missing caching |
| Scalability | Hard-coded limits, no pagination, tight coupling, patterns that won't hold for the next feature |
| Maintainability | Architecture/layer violations, duplication, naming, dead code, magic values, missing error mapping. A new name must spell its objective in full words (camelCase; PascalCase for types; UPPER_SNAKE_CASE for constants). Booleans use `is` / `has` / `can` / `should` / `did` or `was`, phrased positively. Flag shortforms and vague names (`flag`, `status`, `check`, `data`, `tmp`) |
| Tests | Missing tests for new logic, edge cases, error paths; flaky tests |
| UX/A11y | Missing loading/empty/error states, hard-coded strings, touch targets, semantics |
| Scope | For a bug-fix diff: state the root cause (from the user/log), then flag every changed file or hunk it does not explain. Unexplained edits to API/signing/auth, shared base classes, or other callers are 🔴 Critical |

For security-heavy diffs also suggest running `review-security`; for broad bug hunts, `review-bugbot`.

### 5. Report

Name the comparison the user chose. For a branch review the title is `<current> → <base>`. For uncommitted work the title is `uncommitted on <current>`.

```markdown
# Code review — <current> → <base, or "uncommitted">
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

### 6. Wait
Stop after the report. When the user selects IDs, fix only those, then show a summary of the changes. Still never commit or push.
