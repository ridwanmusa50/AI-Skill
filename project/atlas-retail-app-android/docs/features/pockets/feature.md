# Feature: Pockets

Slug: pockets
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
- 2026-12-10: SDK rescan. `PocketsJourney` is the pockets tab. Pocket CRUD is `gen2-pockettailor-client-2` 1.2.0 on `{apiRoot}/pocket-tailor`. Moving money into a pocket reuses the payments catalog. Pocket transactions reuse the accounts transaction list.
