# Pockets API

Structure source: `gen2-pockettailor-client-2` 1.2.0 `PocketTailorClientApi`. The pockets tab loads `PocketsJourney`. Service: `pocket-tailor`. Envelope: raw resource. Auth: Backbase session.

Adding money uses the payments catalog on `payment-order-service`. The pocket's transactions use `GET transaction-manager/client-api/v3/transactions` from the accounts catalog. The pocket's arrangement comes from `arrangement-manager`.

The savings-pouch web URL on the dashboard is the loyalty catalog (`getSavingsPouchUrl`), not this list.

## Flow

1. `GET pocket-tailor/client-api/v2/pockets`
2. Open: `GET pocket-tailor/client-api/v2/pockets/{id}`
3. Create: `POST pocket-tailor/client-api/v2/pockets`. Edit: `PUT pocket-tailor/client-api/v2/pockets/{id}`.
4. Close: `POST pocket-tailor/client-api/v2/pockets/closed`

## Errors

HTTP 401 Unauthorized. HTTP 404 when the pocket id is gone. HTTP 422 when create, edit, or close is rejected. No `{ message, data }` wrapper.
