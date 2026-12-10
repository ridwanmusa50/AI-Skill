# Feature: Payments

Slug: payments
Status: Draft
Ticket: —
Design tool: TBD
API board tool: pending

## Artifacts
| Artifact | Link | Status | Updated |
|---|---|---|---|
| API spec (board) | pending — no Figma frames in this import | | |
| API spec mirror | [api/api-spec.md](api/api-spec.md) | Draft | 2026-12-10 |
| API catalog | [api/catalog.json](api/catalog.json) + [docs/api/conventions.json](../../api/conventions.json) | Draft | 2026-12-10 |

## Decisions log
- 2026-12-10: Structure source `project code` — payment orders, schedule, favourites, global limits, customer transfer limits.
- 2026-12-10: SDK rescan. Submit, progress, update, cancel, and proof of payment are `gen2-paymentorder-client-3` 1.0.1 on `payment-order-service` (v3, not v2). History list is `atlas-payment-order-extension`. Schedules are `atlas-payment-scheduler-service`. Favourites are `atlas-custom-payment-favourite-service`. Customer limits are `atlas-limit-service`.
- 2026-12-10: Favourite title is `favouriteNickName`. Counterparty label is `counterPartyName`. Payment `displayName` moved to `docs/features/display-name`.
