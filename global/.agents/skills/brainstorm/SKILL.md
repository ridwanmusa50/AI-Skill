---
name: brainstorm
description: Runs an interactive discovery session with the user for a new feature or a full system integration, then produces a PRD and a phased implementation plan in the project's feature folder, plus a feature.md manifest that later skills (design-spec, create-design, create-api-spec, develop, create-unit-test) read. Use when the user wants to brainstorm, scope, or define a feature, integration, or PRD.
disable-model-invocation: true
---

# brainstorm

Turn an idea into an approved **PRD** and **phased implementation plan** through discussion. No code is written in this skill.

## Rules

- Discuss before writing. Ask one question at a time with the environment's ask mechanism (AskQuestion in Cursor); give 2-4 concrete options and mark the strongest `(Recommended)` with a reason.
- Don't ask what can be learned from the codebase, existing docs, or a linked ticket — read them first.
- Challenge weak ideas and propose the strongest solution, not the first one.
- Nothing is "done" until the user approves the PRD and the plan.

## Workflow

```
- [ ] 1. Load context
- [ ] 2. Discovery interview
- [ ] 3. Propose approach (2-3 options)
- [ ] 4. Write PRD
- [ ] 5. Write phased implementation plan
- [ ] 6. Write feature.md manifest
- [ ] 7. Review gate
```

### 1. Load context
- Read project `AGENTS.md`, `README`, and existing `docs/features/*` to learn architecture and conventions.
- If the user gives a Jira/Confluence link or ticket ID, read it (Atlassian MCP) before asking anything.
- For integrations, identify the existing modules, services, and APIs that will be touched.

### 2. Discovery interview
Cover these topics, skipping any already answered:

| Topic | Examples |
|---|---|
| Problem & goal | What problem, for whom, what does success look like (metric)? |
| Scope | In scope, explicitly out of scope, MVP vs later |
| Users & roles | Who uses it, permissions, entry points |
| User flows | Happy path, alternative paths, cancel/back behaviour |
| Edge cases | Empty, offline, timeout, partial data, duplicates, expired session |
| Errors | Validation, server errors, retry rules, user-facing messages |
| Integration | Systems, APIs, auth, webhooks, third-party SDKs, data ownership |
| Non-functional | Performance targets, security/compliance, analytics, localization, accessibility |
| Platforms | iOS / Android / web differences |
| Screen sizes | Small/large phones, foldables (closed/open), tablets, landscape — which are supported? |
| Rollout | Feature flag, migration, backward compatibility, release timing |

Summarize understanding back to the user before moving on.

### 3. Propose approach
Give 2-3 options with tradeoffs (effort, risk, scalability), recommend one, and get a decision.

### 4. Write PRD
Use the PRD template in [templates.md](templates.md). Every requirement gets an ID (`FR-1`, `NFR-1`) and testable acceptance criteria — `create-unit-test` maps tests to these IDs.

### 5. Write phased implementation plan
Use the plan template in [templates.md](templates.md). Each phase is independently shippable or testable, lists tasks, dependencies, risks, and the skill to run next (`design-spec`, `create-design`, `create-api-spec`, `develop`, `create-unit-test`).

### 6. Write feature.md manifest
Use the manifest template in [templates.md](templates.md). Leave links for later skills as `TBD`.

### Output location
Always inside the project feature folder. Slug: lowercase kebab-case (e.g. `duitnow-qr-payment`); confirm it with the user.

```
docs/features/<feature-slug>/          # THIS skill
  feature.md
  PRD.md
  implementation-plan.md
  design/                              # later: design-spec + create-design
  api/                                 # later: create-api-spec
```

Create only the root files in this skill (`feature.md`, `PRD.md`, `implementation-plan.md`). Leave `design/` and `api/` for later skills; still list those artifact rows as `TBD` in `feature.md`.

### 7. Review gate
Present the file links and a short summary of key decisions and open questions. Wait for explicit approval; apply edits and repeat. Then set `Status: Approved` in `feature.md`.
