# Digital onboarding API

Structure source: the flow modules under `digital-onboarding/`. Envelope: the collection JSON the flow client returns. Auth: the onboarding session headers (`NetworkConnectorBuilder`).

Credit-card onboarding is a different host prefix. Use `docs/features/credit-card-onboarding` for `atlas-cc-onboarding` collections, the credit-card interaction, and the username and password policies.

## Flow

`GET client-api/collections/v2/collections/{collectionName}`

`{collectionName}` is the name configured on that step:

- About You countries
- Personal details ethnics
- Product selector products

The step submit itself is the flow interaction client (`submit(actionName, payload)`), not a path hardcoded in these use cases.

## Errors

HTTP 401 Unauthorized. HTTP 404 when the collection name is unknown.
