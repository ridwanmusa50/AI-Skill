# Credit card onboarding API

Structure source: project code (`CollectionApi`, `InteractionApi`, `CredentialUseCaseImpl`). Auth: Backbase session on the onboarding host.

Login, passcode, and biometric after enrollment are the Backbase Identity journey. They are not separate Atlas paths in this catalog.

Display name is only in `docs/features/display-name`. Do not add it to the application payload from this spec.

## Flow

1. Product list: `GET /api/atlas-cc-onboarding/client-api/collections/v2/collections/{collectionName}`.
2. Each wizard step: `POST atlas-cc-onboarding/client-api/interaction/v2/interactions/credit-card/actions/{actionName}`.

`actionName` is the step (`start-interaction` and the later action names the flow already uses). The JSON body is always:

```json
{ "payload": {}, "interactionId": "<id from the previous step, omitted on the first call>" }
```

The step response carries the next interaction id and the step body. Keep that id and send it on the following POST. HTTP 422 stays on the same step.

3. Before the customer picks a username or password, load the rules:

- `GET identity-proxy/client-api/v1/identity/policies/username`
- `GET identity-proxy/client-api/v1/identity/policies/password`

Employment and postal lookups during the form reuse `profile.getEmploymentDetails` and `profile.lookupPostalCode`.

## Errors

HTTP 401 Unauthorized. HTTP 404 on an unknown collection name. HTTP 422 on a rejected step. No `{ message, data }` wrapper.
