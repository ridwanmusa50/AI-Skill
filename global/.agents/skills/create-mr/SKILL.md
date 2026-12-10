---
name: create-mr
description: Creates a pull request or merge request on GitHub, GitLab, or Bitbucket (detected from git remote -v, confirmed by the user) from the current branch to a target branch the user chooses, after analysing every commit and the full diff between the branches and writing the description in the user's template — adding a Release Notes section for non-technical readers when the target is main or master. Creates it from the user's machine via CLI or API token, or explains how to set that up. Shows the draft for approval first and never pushes. Use when the user asks to create an MR, PR, merge request, or pull request.
disable-model-invocation: true
---

# create-mr

Draft → approve → create. **Never push, commit, force-push, or merge.**

## Workflow

```
- [ ] 1. Identify repo, host, branches
- [ ] 2. Collect commits + diff
- [ ] 3. Draft title + description
- [ ] 4. Review gate
- [ ] 5. Create MR/PR
```

### 1. Identify
- Run `git remote -v` and detect the host from the push URL: `github.com` → GitHub; `gitlab` → GitLab (gitlab.com or self-hosted); `bitbucket.org` → Bitbucket Cloud; other Bitbucket hosts (e.g. `/scm/` in the URL, port 7999) → Bitbucket Server/Data Center. With several remotes, use `origin` unless the user says otherwise.
- Ask the user to confirm the host (GitHub / GitLab / Bitbucket) with the detected one marked `(Recommended)`.
- Source: `git branch --show-current`. Target: ask if not given (offer `develop`, `main`/`master`, recent release branches).
- `git fetch origin <target>` (fetch only). Check the source branch exists on the remote and is up to date (`git status -sb`, `git rev-parse origin/<source>`). If not pushed or behind, stop and tell the user to push — don't push.

### 2. Collect
- Commits: `git log origin/<target>..HEAD --reverse --format="%h %s%n%b"`
- Stat: `git diff origin/<target>...HEAD --stat`
- Per commit: `git show <sha> --stat` and read the meaningful hunks.
- Full diff: `git diff origin/<target>...HEAD` — read the important files completely, not just the stat.
- Context: `feature.md`/PRD if present; ticket IDs from branch name and commits (e.g. `ABC-123`); Sentry links/IDs in commit messages.
- Group changes into features, fixes, refactors, tests, config.

### 3. Draft
**Title:** `<type>(<branch name>): <summary>` (same convention as `create-commit-message`), or the ticket title if the team uses that — confirm in the review gate.

**Description:** pick the template by target branch and fill every section; write `N/A` for sections that don't apply. Don't paste raw test commands in Testing — describe what was validated and the results. For Screenshots, list UI changes and ask the user to attach images (they can't be generated from the diff).

#### Target is any branch except `main` / `master`

```
### Summary:
[Brief overview of changes. Include how to test and any specific data/scenarios (e.g. customer_email).]

### Changes:
- [Key changes and features]

### Fixes:
- [Bugs or issues addressed]

### Screenshots (if applicable):
[For UI changes]

### Testing:
[How changes were validated (describe results; avoid copy-pasting exact test commands)]

### Related Issues:
[Sentry or task references]

### Additional Notes:
[Extra context for reviewers]

Please review and merge when ready.
```

#### Target is `main` or `master`

```
### Summary:
[Brief overview of changes. Include how to test and any specific data/scenarios (e.g. customer_email).]

### Changes:
- [Key changes and features]

### Fixes:
- [Bugs or issues addressed]

### Screenshots (if applicable):
[For UI changes]

### Testing:
[How changes were validated (describe results; avoid copy-pasting exact test commands)]

### Related Issues:
[Sentry or task references]

### Additional Notes:
[Extra context for reviewers]

### Release Notes:
[What's need to expect for that releases for non technical team can understand]

Please review and merge when ready.
```

Release Notes: plain language, no code terms, written for ops/CS/business — what users will see or notice, what changed in behaviour, any action needed.

### 4. Review gate
Show source → target, commit count, title, and the full description. Ask: create now, edit, or copy only. Do not create until approved.

### 5. Create (on the user's machine)
Check access first, then create with the first method that works. Write the description to a temp file and pass the file, so the template's Markdown and newlines are kept.

| Host | Check | Create |
|---|---|---|
| GitHub | `gh auth status` | `gh pr create --base <tgt> --head <src> --title "<title>" --body-file <file>` |
| GitLab | `glab auth status` | `glab mr create --source-branch <src> --target-branch <tgt> --title "<title>" --description <file contents>` (PowerShell: `(Get-Content -Raw <file>)`; bash: `"$(cat <file>)"`); or REST `POST /api/v4/projects/:id/merge_requests` with `GITLAB_TOKEN` |
| Bitbucket Cloud | env `BITBUCKET_EMAIL` + `BITBUCKET_API_TOKEN` set | REST `POST https://api.bitbucket.org/2.0/repositories/<workspace>/<repo>/pullrequests` (body: `title`, `description`, `source.branch.name`, `destination.branch.name`) |
| Bitbucket Server/DC | env `BITBUCKET_TOKEN` set | REST `POST https://<host>/rest/api/1.0/projects/<key>/repos/<slug>/pull-requests` with `Authorization: Bearer` |

**If access is missing**, stop and give the user the fix for their host (don't install or log in for them unless they ask):

| Host | Setup |
|---|---|
| GitHub | Install `winget install GitHub.cli` (macOS `brew install gh`), then `gh auth login` |
| GitLab | Install `winget install glab.glab` (macOS `brew install glab`), then `glab auth login` (self-hosted: `--hostname <host>`); or create a personal access token with `api` scope and set `GITLAB_TOKEN` |
| Bitbucket Cloud | Create an Atlassian API token with Bitbucket pull-request write scope, then set `BITBUCKET_EMAIL` and `BITBUCKET_API_TOKEN` as user environment variables (Windows: `setx`, then restart Cursor) |
| Bitbucket Server/DC | Create an HTTP access token (Profile › Manage account › HTTP access tokens, repository write), set `BITBUCKET_TOKEN` |

**Fallback** (no access yet): copy the description to the clipboard (`Set-Clipboard` on Windows, `pbcopy` on macOS) and open the prefilled create page:
- GitHub: `<repo-url>/compare/<tgt>...<src>?expand=1`
- GitLab: `<repo-url>/-/merge_requests/new?merge_request[source_branch]=<src>&merge_request[target_branch]=<tgt>`
- Bitbucket Cloud: `<repo-url>/pull-requests/new?source=<src>&dest=<tgt>`
- Bitbucket Server/DC: `<repo-url>/pull-requests?create&sourceBranch=refs/heads/<src>&targetBranch=refs/heads/<tgt>`

Never print, log, or write tokens to files. Return the PR/MR link when created and record it in `feature.md` if one exists.
