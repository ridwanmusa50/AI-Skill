# Feature: Credit card onboarding

Slug: credit-card-onboarding
Status: Draft
Ticket: —
API board tool: pending

## Artifacts
| Artifact | Link | Status | Updated |
|---|---|---|---|
| API spec (board) | pending | | |
| API spec mirror | [api/api-spec.md](api/api-spec.md) | Draft | 2026-12-10 |
| API catalog | [api/catalog.json](api/catalog.json) | Draft | 2026-12-10 |

## Decisions log
- 2026-12-10: Structure source `project code`. Product list is a collection GET. Each wizard step is POST `{ payload, interactionId }` to an action name. Username and password rules are identity-proxy policy GETs. Display name moved to `docs/features/display-name`.
