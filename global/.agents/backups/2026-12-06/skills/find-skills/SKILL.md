---
name: find-skills
description: Finds agent skills from the open skills ecosystem (skills.sh, `npx skills`, GitHub), checks whether an equivalent skill is already installed, interviews the user on how they will use it, proposes a tailored improved version, and only installs after the user reviews and approves. Use when the user asks "is there a skill for X", "find a skill", wants to extend agent capabilities, or wants to compare a new skill with installed ones.
disable-model-invocation: true
---

# find-skills

Find the best skill for a need, tailor it to how the user works, and never install anything without explicit approval.

## Rules

- Never install, overwrite, or delete a skill until the user approves the final draft.
- Always report whether an equivalent skill is already installed before proposing a new one.
- Ask with the environment's ask mechanism (AskQuestion in Cursor), one question at a time, with a recommended option marked `(Recommended)`.

## Workflow

```
- [ ] 1. Clarify the need
- [ ] 2. Scan installed skills
- [ ] 3. Search the ecosystem
- [ ] 4. Present candidates + overlap report
- [ ] 5. Interview: how will the user use it?
- [ ] 6. Draft the tailored skill
- [ ] 7. Review gate
- [ ] 8. Install (only after approval)
```

### 1. Clarify the need
Identify the domain, the concrete task, and the trigger ("when should this run?"). Ask only if the request is ambiguous.

### 2. Scan installed skills
Read the frontmatter (`name`, `description`) of every `SKILL.md` in:

| Scope | Location |
|---|---|
| General (all agents) | `~/.agents/skills/` (`~/.cursor/skills` may be a junction to it) |
| Cursor built-in | `~/.cursor/skills-cursor/` (read-only, never edit) |
| Plugins | `~/.cursor/plugins/cache/**/SKILL.md` |
| Project | `<repo>/.cursor/skills/`, `<repo>/.agents/skills/`, `<repo>/.claude/skills/` |

Classify each installed skill against the need as **Same** (same job), **Overlap** (partly covers it), or **Unrelated**.

### 3. Search the ecosystem
1. Check the [skills.sh](https://skills.sh/) leaderboard for the domain.
2. Run `npx skills find <keywords>`; try 2-3 keyword variants.
3. Verify quality before recommending: install count (prefer 1K+), source reputation (official orgs such as `vercel-labs`, `anthropics`, `google`, `microsoft`), repo stars, last update.
4. Read the candidate's `SKILL.md` (from the repo) so the comparison is based on content, not the title.

### 4. Present candidates + overlap report

```markdown
## Candidates for "<need>"
| # | Skill | Source | Installs | What it does | Fit |
|---|---|---|---|---|---|

## Already installed
| Installed skill | Location | Relation (Same / Overlap) | Gap vs candidate |
|---|---|---|---|

Recommendation: <install new / improve installed one / merge both / skip> — <reason>
```

If an installed skill is **Same**, ask the user to confirm: keep existing, replace, or merge.

### 5. Interview
Ask how the user will use the skill, one question at a time:
- Trigger: explicit name only, or auto-invoke on context?
- Scope: general (`~/.agents/skills`) or this project only?
- Inputs they will give (links, files, ticket IDs) and outputs they expect (files, format, tone).
- Approval gates they want (e.g. "never change code before I ask").
- Team conventions to bake in (naming, templates, tools).

### 6. Draft the tailored skill
Draft into a review folder first (not the live skills folder), e.g. `<personal-store>/skill-drafts/<name>/SKILL.md`. Keep `SKILL.md` under 500 lines; move long references into one-level-deep sibling files. Use the user's exact wording for any templates they provided.

### 7. Review gate
Show: the draft path(s), a diff against the original candidate or the installed skill, and the list of customizations. Wait for explicit approval. Apply requested edits and repeat until approved.

### 8. Install
Only after approval:
- Ecosystem skill as-is: `npx skills add <owner/repo@skill> -g -y`
- Tailored skill: copy the approved draft folder into the chosen scope.
- If replacing an installed skill, back it up first to `<scope>/_backup/<name>-<yyyymmdd>/`.

Confirm the final location and how to invoke it.
