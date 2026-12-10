# Feature: PFM

Slug: pfm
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
- 2026-12-10: Structure source `project code`. Two hosts: Atlas `init-pfm-info`, then the PFM API. PFM list shape is `{ data, links, meta, included }`, snake_case, amount integer minor units.
- 2026-12-10: Category and merchant labels are `included.attributes.name`. Display name moved to `docs/features/display-name`.
