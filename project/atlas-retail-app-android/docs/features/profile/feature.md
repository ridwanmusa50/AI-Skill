# Feature: Profile

Slug: profile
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
- 2026-12-10: Structure source `project code`. The customer name on `GET /client-api/v2/users/me` is `fullName`. Display name moved to `docs/features/display-name`.
- 2026-12-10: SDK rescan. Email, phone, and postal add/update/delete are `user-manager-api-v2` `/users/me` paths. Password change is `POST user-manager/client-api/v2/users/identities/password`. Address search is `address-autocomplete/client-api/v1/address`.
