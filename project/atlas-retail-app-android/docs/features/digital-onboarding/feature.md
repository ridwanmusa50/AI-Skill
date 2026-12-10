# Feature: Digital onboarding

Slug: digital-onboarding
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
- 2026-12-10: SDK rescan. About You, personal details, and the product selector load `client-api/collections/v2/collections/{name}` on the flow client base URL. Credit-card onboarding uses the `atlas-cc-onboarding` prefix and stays in `docs/features/credit-card-onboarding`.
