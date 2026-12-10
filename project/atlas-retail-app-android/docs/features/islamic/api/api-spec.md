# Islamic (Kestrl) API

Structure source: project code (`IslamicApi`). Envelope: raw object. Auth: Backbase session.

The bootstrap name is `firstName` and `lastName`. Display name is only in `docs/features/display-name`.

## Flow

1. `GET atlas-dis-faith-service/client-api/v2/init-kestri-info`

The body includes `apiUrl` (open this in the webview), `id`, `firstName`, `lastName`, `clientId`, and `clientSecret`. Do not put the secret in a sample, log, or board.

2. Contact data is not a second Islamic API. Reuse `profile.getPersonalProfile` (`user-manager/client-api/v2/users/me/profile`).
3. A payment receipt opened from this area reuses `payments.getPaymentOrder` (`GET payment-order-service/client-api/v3/payment-orders/{id}`).

## Errors

HTTP 401 Unauthorized. No shared error envelope.
