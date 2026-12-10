# brainstorm templates

## PRD.md

```markdown
# PRD: <Feature name>

| Field | Value |
|---|---|
| Status | Draft / In review / Approved |
| Owner | <name> |
| Ticket | <JIRA-123> |
| Last updated | <yyyy-mm-dd> |

## 1. Problem
<What problem, who has it, evidence>

## 2. Goals & success metrics
- Goal: ...
- Metric: ... (target)

## 3. Non-goals
- ...

## 4. Users & entry points
| User/role | Entry point | Permission |
|---|---|---|

## 5. User flows
### 5.1 Happy path
1. ...
### 5.2 Alternative paths
- ...
(Mermaid flowchart optional)

## 6. Functional requirements
| ID | Requirement | Acceptance criteria (Given/When/Then) | Priority |
|---|---|---|---|
| FR-1 | ... | Given ..., when ..., then ... | Must |

## 7. Edge cases & error handling
| ID | Scenario | Expected behaviour | User message |
|---|---|---|---|
| EC-1 | No network | ... | ... |

## 8. Non-functional requirements
| ID | Area | Requirement |
|---|---|---|
| NFR-1 | Performance | Screen interactive < 1s on mid-range device |
| NFR-2 | Security | ... |

## 9. Integration & data
- Systems/APIs involved, auth, data ownership, new vs existing endpoints

## 10. Analytics
| Event | Trigger | Properties |
|---|---|---|

## 11. Platform & screen sizes
- iOS: ...
- Android: ...
- Supported sizes: Small / Medium / Large phones, Foldable closed / open, Tablet (Y/N), Landscape (Y/N)
- Size-specific behaviour: ... (e.g. two-pane on foldable open)

## 12. Rollout
- Feature flag, migration, backward compatibility, release target

## 13. Open questions
- [ ] ...
```

## implementation-plan.md

```markdown
# Implementation plan: <Feature name>

PRD: [PRD.md](PRD.md)

## Overview
<Chosen approach in 3-5 sentences, and why>

## Phase 1 — <name> (e.g. Design spec & API contract)
- Goal: ...
- Tasks:
  - [ ] ... (skill: design-spec)
  - [ ] ... (skill: create-api-spec)
- Deliverables: ...
- Requirements covered: FR-1, FR-2
- Dependencies: ...
- Risks / mitigation: ...
- Exit criteria: ...

## Phase 2 — <name> (e.g. Core implementation)
...

## Phase 3 — <name> (e.g. Edge cases, tests, hardening)
...

## Phase 4 — <name> (e.g. Rollout)
...

## Requirement traceability
| Requirement | Phase | Design | API | Code | Test |
|---|---|---|---|---|---|
| FR-1 | 2 | ☐ | ☐ | ☐ | ☐ |
```

## feature.md (manifest shared by all workflow skills)

```markdown
# Feature: <Feature name>

Slug: <feature-slug>
Status: Draft
Ticket: <JIRA-123>
Design tool: TBD (Figma / FigCraft — set by design-spec)
Global design system: [docs/design-system.md](../../design-system.md)

## Artifacts
| Artifact | Link | Status | Updated |
|---|---|---|---|
| PRD | [PRD.md](PRD.md) | Draft | |
| Implementation plan | [implementation-plan.md](implementation-plan.md) | Draft | |
| Feature design spec | TBD → `design/` (design-spec) | | |
| Screens + prototypes (iOS / Android / Foldable) | TBD → `design/` (create-design) | | |
| API spec (board) | TBD → `api/<slug>-api.figcraft` or FigJam URL (create-api-spec) | | |
| API spec mirror | TBD → `api/api-spec.md` (create-api-spec) | | |
| API catalog | TBD → `api/catalog.json` + `docs/api/conventions.json` (create-api-spec) | | |
| Test fixtures | TBD | | |
| Merge requests | TBD | | |

Folder layout (owned by later skills): `design/` = design-spec + create-design; `api/` = create-api-spec board + markdown mirror + `catalog.json`. Project conventions: `docs/api/conventions.json`.

## Decisions log
- <yyyy-mm-dd>: <decision> — <reason>
```
