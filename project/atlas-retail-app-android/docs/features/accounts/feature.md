# Feature: Accounts

Slug: accounts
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
- 2026-12-10: Structure source `project code`. The app points account, payment, pocket, and notification loaders at `{apiRoot}/arrangement-manager`.
- 2026-12-10: SDK rescan. Product summary and arrangement-by-function paths are from `gen2-arrangement-client-2` 1.2.0. Transaction list is `GET transaction-manager/client-api/v3/transactions` from `transactions-api-v3` 1.0.0.
- 2026-12-10: Product display name moved to `docs/features/display-name`.
