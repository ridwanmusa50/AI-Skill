---
name: create-commit-message
description: Writes a Conventional Commits message (feat, fix, chore, perf, refactor, test, docs, style, build, ci, revert) from the changed files, using the current branch name as the scope and a body that explains the issue and the changes made. Only outputs the message — never stages, commits, or pushes. Use when the user asks for a commit message.
disable-model-invocation: true
---

# create-commit-message

Output a ready-to-paste commit message. **Never run `git add`, `git commit`, or `git push`.** The user commits.

## Steps

1. Get the branch: `git branch --show-current`.
2. Get the changes: if anything is staged, use `git diff --cached` (and `--stat`); otherwise use `git diff` plus untracked files from `git status --porcelain`. Say which set was used.
3. Read the diff (and the surrounding code if needed) to understand **why** the change was made, not just what lines changed.
4. Pick the type:

| Type | When |
|---|---|
| `feat` | New user-facing capability |
| `fix` | Bug fix |
| `perf` | Performance improvement without behaviour change |
| `refactor` | Code change without behaviour change |
| `test` | Tests only |
| `docs` | Documentation only |
| `style` | Formatting only |
| `build` | Dependencies, build config |
| `ci` | CI pipeline |
| `chore` | Maintenance not covered above |
| `revert` | Reverts a commit |

Breaking change: add `!` after the scope and a `BREAKING CHANGE:` footer.

5. If the diff mixes unrelated changes, say so and suggest splitting, with one message per group. For a `fix`, every changed file must be explained by the root cause; list any that isn't as "unrelated — verify or revert" before the message.

## Format

```
<type>(<branch name>): <summary>
<description on issue and changed made>
1. Issue from ....
2. ...
```

- Summary: imperative or descriptive, lowercase start, no trailing period, ≤ 72 characters for the whole first line where possible.
- Description: one or two sentences on the problem and the fix.
- Numbered list: root cause / issue first, then each key change.

## Example

```
fix(feature/DUIT-142-duitnow-qr): app crash when open duit now qr
App crashed when opening the DuitNow QR screen because the merchant name was null in the QR payload. Added null-safe parsing and a fallback label.
1. Issue from MerchantInfo.fromJson force-unwrapping merchantName when the QR omits tag 59.
2. Made merchantName nullable and fall back to "Merchant" in the QR header.
3. Added unit tests for QR payloads without merchant name.
```

Output only the message in a code block, then one line saying which changes (staged / unstaged) it covers.
