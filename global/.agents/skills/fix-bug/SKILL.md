---
name: fix-bug
description: Use when the user reports a bug, crash, error, failing test, or pastes a log, stack trace, or HTTP/API error and wants it fixed. Runs a scope-locked fix - prove the root cause, edit only the files that cause explains, self-check the diff, draft the commit message, then stop for the user's review. Not for new features or refactors.
---

# fix-bug

A log is evidence, not a to-do list. Fix the one cause the user reported. **Never commit, push, tag, or merge.**

## Workflow

```
- [ ] 1. Find the root cause
- [ ] 2. Declare scope
- [ ] 3. Make the smallest fix
- [ ] 4. Verify
- [ ] 5. Scope check
- [ ] 6. Draft commit message and stop
```

### 1. Root cause
- Quote the log line and the `file:line` it points to. Read the code and its direct callers; never infer from a name.
- If the cause is not provable from the log and code, switch to Plan mode (`SwitchMode`) and investigate read-only. Use `systematic-debugging` if available. Do not guess-patch.

### 2. Declare scope (before the first edit)
State three lines:
- **Cause:** one sentence with `file:line`.
- **Will touch:** exact files (max 3).
- **Will not touch:** the nearby areas that look tempting.

Ask the user first (one question, with options) when the fix needs more than 3 files, or any API, signing, auth, networking, shared base class, build config, or DB schema file and the cause is not clearly in it.

### 3. Fix
Smallest change that removes the cause. No refactors, renames, formatting, cleanups, or fixes for other things the log shows. Mention those at the end instead.

### 4. Verify
Run the project's compile and test commands (see its `AGENTS.md`) and read the output. Add a regression test with `create-unit-test` when the project has test setup; otherwise say why not. Never claim a fix works without evidence.

### 5. Scope check
Compare `git diff` against the declared file list. Any changed file not in the list: revert it or justify it in one line. Never leave an unexplained edit.

### 6. Draft and stop
Output the commit message in the `create-commit-message` format (message only, not committed), then a short report:

```
Cause: ...
Touched: ...
Not touched (deliberately): ...
Also noticed (not fixed): ...
Verified: <command> -> <result>
```

Stop and wait for the user's review. Offer `review-code` for a full review before a merge request.
