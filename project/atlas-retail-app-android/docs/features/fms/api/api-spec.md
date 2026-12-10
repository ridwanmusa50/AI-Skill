# FMS API

Structure source: project code (`FMSPaymentChallengeAPI`). Envelope: raw object. Auth: Backbase session.

This sits inside the payments flow. It is not a screen the customer opens from the dashboard.

## Flow

1. After `payments.validatePayment`, `POST /atlas-fms-service/client-api/v1/fms/analyze`.
2. Read `riskResult.riskScoreBand` and `requiredCredential`. If no step-up is required, return to payment submit.
3. If step-up is required, `POST /atlas-fms-service/client-api/v1/fms/challenge` and show `challengeQuestion`.
4. `POST /atlas-fms-service/client-api/v1/fms/authenticate` with the answer. A failed match stays on the step-up screen (HTTP 422 or an `error` object on HTTP 200 — the client model has both). Do not submit the payment until authenticate succeeds.

```json
{
  "riskResult": { "riskScore": 10, "riskScoreBand": "LOW", "triggeredRule": null },
  "identificationData": null,
  "requiredCredential": null,
  "deviceResult": null
}
```

Do not log device tokens or challenge answers.
