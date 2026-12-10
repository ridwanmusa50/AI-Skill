# Feature: Account statements

Slug: account-statements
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
- 2026-12-10: Structure source `project code`. E-statement is JSON `{ content, filename }` (base64). Transaction export is binary PDF. Credit-card statement download also lives on the cards catalog.
- 2026-12-10: SDK rescan. E-statement service is `atlas-estatements-service`. Custom PDF export is transaction-manager v2. The accounts journey export is transaction-manager v3.
