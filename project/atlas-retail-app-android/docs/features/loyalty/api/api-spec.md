# Loyalty and savings pouch API

Structure source: project code (`LifeStyleApi`, `PouchApi`). Envelope: raw object `{ "url": "..." }`. Auth: Backbase session.

These responses are only `{ "url" }`. Display name is only in `docs/features/display-name`.

## Flow

1. Lifestyle tile: `GET /atlas-dis-loyalty-service/client-api/v2/get-loyalty-url`, then open `url`.
2. Savings pouch tile: `GET atlas-dis-loyalty-service/client-api/v2/get-savings-pouch-url`, then open `url`.

```json
{ "url": "https://example.invalid/loyalty" }
```

## Errors

HTTP 401 Unauthorized. Empty or missing `url` is an error state on the tile, not a second endpoint.
