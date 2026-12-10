---
name: create-release-history
description: Adds a plain-language entry per release version merged to main or master into a single CHANGELOG.md at the repo root (newest first), using the format "## 🚀 Released <App/SDK name> [version] - date" followed by bullet points. Covers user-visible changes and meaningful under-the-hood work (faster screens, fewer crashes, more reliable flows) inferred from commits and file paths. Gathers facts from git tags, merged PRs/MRs (GitHub, GitLab, Bitbucket), commits, and app version files. Can backfill missing versions. Only edits CHANGELOG.md — never commits, tags, or pushes. Use when the user asks for release history, changelog, or release notes for a version.
disable-model-invocation: true
---

# create-release-history

Keep **one `CHANGELOG.md`** at the repo root. Each release is a short heading plus plain-language bullet points. Newest first.

## Rules

- Only edit `CHANGELOG.md`. Never `git commit`, `git tag`, `git push`, or create releases on the host.
- Facts come from git and the PR/MR host; don't invent product behaviour. Mark anything inferred.
- Never rewrite existing entries unless the user asks; add new versions at the top.
- Prefer **specific** bullets. Never invent a generic "No user-facing changes" / "CI-only" / "empty range" line when there are real commits — dig into the diff and describe the impact.
- Show the draft entry for review before writing; wait for approval.

## What to write in bullets

Write everyday language. Prefer impact over implementation. One bullet per change.

| Kind of change | How to phrase it |
|---|---|
| New feature / UI | What the user can do now, and on which screen |
| Bug fix | What went wrong before and what happens now (name the screen/flow) |
| Performance (`perf`, profiling, list/image optimisations) | Which screen or flow is faster / smoother / uses less data |
| Reliability / crash / null safety | Which screen or action is more stable |
| Security / auth / session | What is safer for the user (e.g. session refreshes without re-login) |
| API / SDK behaviour | What integrators or the app notice (timeouts, retries, response handling) |
| Analytics / logging | Only if support/ops benefit — what they can see or diagnose better |
| Pure CI / build / dependency bump with no app impact | "Build and release pipeline updates only — no change to app behaviour." (one bullet max) |
| Truly empty range (same commit as previous tag) | "No code changes since the previous release (tag points to the same commit)." — ask the user to confirm the tag |

**Do not** put file paths, class names, ticket IDs, or commit hashes in the bullets. Use them only while researching.

## Workflow

```
- [ ] 1. Detect host, release branch, version source, product name
- [ ] 2. Choose version(s) to add
- [ ] 3. Find the range for each version
- [ ] 4. Collect PRs/MRs, commits, and file impact
- [ ] 5. Draft entries
- [ ] 6. Review gate
- [ ] 7. Insert into CHANGELOG.md
```

### 1. Detect
- Host from `git remote -v` (GitHub / GitLab / Bitbucket Cloud / Server), confirmed with the user — same detection and access rules as `create-mr`.
- Release branch: `main` or `master` (whichever exists on `origin`).
- `git fetch origin --tags` (fetch only).
- Version sources, in order: semver tags (`git tag --list --sort=-v:refname`), app version files (`pubspec.yaml` `version:`, Android `versionName`/`versionCode`, iOS `MARKETING_VERSION`/`CURRENT_PROJECT_VERSION`, `package.json`), merge commits/PR titles on main mentioning a version (e.g. `release/2.4.0`).
- Product name: from `CHANGELOG.md` existing headings, `README` title, `pubspec.yaml` `name`, `package.json` `name`, or app display name — ask once if unclear (e.g. "DuitNow" or "Payments SDK").
- Read `CHANGELOG.md` (if present) to find versions already documented.

### 2. Choose
Ask (with detected options): latest release only, a specific version/tag, or **backfill** every version missing from `CHANGELOG.md`.

### 3. Range per version
- With tags: `<previous tag>..<this tag>` (use `git rev-list --count` — if `0`, the range is empty).
- Without tags: between merge commits on main where the version file changed (`git log --first-parent origin/<main> -- <version file>`).
- Release date: tag date, or the merge commit date into main (`yyyy-mm-dd`).

### 4. Collect
Gather enough to name **screens and impact**, not only commit titles:

1. Merged PRs/MRs into main in the range (reuse **Release Notes** / **Fixes** when present):
   - GitHub: `gh pr list --base <main> --state merged --search "merged:<from>..<to>" --json number,title,body,url,mergedAt,author`
   - GitLab: `glab mr list --target-branch <main> --merged` (then `glab mr view <id>`), or REST
   - Bitbucket: REST merged PRs to `<main>`
   - No access: merge commits (`git log --first-parent --merges <range>`)
2. Commits: `git log <range> --no-merges --format="%h %s"`; group by Conventional Commit type (`feat` / `fix` / `perf` / `refactor` / `chore` / …).
3. **File impact** (required when UI wording is unclear): `git diff --stat <range>` and, for the top changed paths, `git log <range> --oneline -- <path>`. Map folders/files to product areas (e.g. `wallet/`, `duitnow/`, `qr/` → wallet / DuitNow QR screen; `payment/` → payment flow). Use `docs/features/*/feature.md` or route names when available.
4. Read PR/MR bodies and meaningful commit messages for "why", not only "what file".

If the first pass looks "CI-only", still check whether any app/SDK source under `lib/`, `src/`, `app/`, `android/`, `ios/` changed. Only treat the release as pipeline-only when **no** product source changed.

### 5. Draft
`CHANGELOG.md` structure (create the file with the title if missing):

```markdown
# Changelog

## 🚀 Released <App name/sdk name> [2.4.0] - 2026-12-01
- <Specific impact — screen/flow named when known>
- <…>

## 🚀 Released <App name/sdk name> [2.3.1] - 2026-11-20
...
```

Examples:

```markdown
## 🚀 Released DuitNow [2.4.0] - 2026-12-01
- Customers can pay with DuitNow QR from the wallet home screen.
- Opening a QR that has no merchant name no longer crashes the app.
- The DuitNow QR screen opens faster after scanning.

## 🚀 Released Payments SDK [2.3.1] - 2026-11-20
- Payment history scrolls more smoothly when there are many past transactions.
- Failed card payments show a clearer retry message on the payment confirmation screen.
- Build and release pipeline updates only — no change to app behaviour.
```

### 6. Review gate
Show the draft entry (or entries) exactly as they will be inserted. If any bullet was inferred from file paths alone, say so briefly in chat (not in `CHANGELOG.md`) so the user can correct the screen name. Wait for approval.

### 7. Insert
Insert new entries below the `# Changelog` title, newest first. If an entry for that version already exists, show a diff and ask before replacing it.
