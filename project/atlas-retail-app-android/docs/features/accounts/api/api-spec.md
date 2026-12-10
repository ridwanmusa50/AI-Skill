# Accounts API

Structure source: `gen2-arrangement-client-2` 1.2.0 and `transactions-api-v3` 1.0.0, plus the Atlas call sites. Envelope: raw resource. Auth: Backbase session.

Account title (`displayName`) is specified only in `docs/features/display-name`. Use the arrangement `id` as the key passed into payments (`originatorArrangementId`), statements (`arrangementId`), and PFM (`account_no` only after the PFM account mapping).

## Flow

1. Dashboard and the pay-from picker call `GET arrangement-manager/client-api/v2/productsummary/context/arrangements` (`getArrangementsByBusinessFunction`) with the business function, resource, and privilege for that screen.
2. Notification account settings call `GET arrangement-manager/client-api/v2/productsummary` (`getProductSummary`).
3. The chosen arrangement `id` is the id for statements and for payment `originatorArrangementId`.
4. Deposit transactions: `GET transaction-manager/client-api/v3/transactions` with `arrangementId`, `from`, `size`, and `orderBy=checkSerialNumber` (the BMMB use case forces that order). PDF export is the account-statements catalog. Credit-card transactions use the cards catalog (`/transaction-manager/client-api/v2/transactions`).

The same arrangement client is also constructed for pockets, insights, and the payment journey. Those screens use the two product-summary calls above or the arrangement id they already hold. This catalog does not copy every arrangements endpoint on the client (balance history, unlink, user preferences).

## Errors

HTTP 401 Unauthorized when the session is missing. No `{ message, data }` wrapper.
