# DuitNow API

Structure source: project code. Envelope: raw object or raw array. Auth: Backbase session.

Paying someone continues in the **payments** catalog (`validate` then `payment-orders`, then FMS). This catalog is the DuitNow-specific lookups.

Show `accountName` for the proxy account. `displayName` is only in `docs/features/display-name`.

TnC is `atlas-user-extension-service`. DuitNow ID maintenance is `atlas-dis-duitnow-maint-service`. Bank list, beneficiary validate, and QR already include their service in the path because those clients use `{apiRoot}` as `serverUri`.

## Transfer flow

1. `GET atlas-user-extension-service/client-api/v1/consent/duitnow-tnc` → `{ "consentDuitNowTnC": false }`. If false, `PUT` the same path after the customer accepts.
2. `GET /atlas-core-service/client-api/v1/getRppBankList`

```json
[{ "bankName": "Bank Muamalat", "rppBankCode": "BMMB" }]
```

3. `POST /beneficiary-validation-service/client-api/v0/validate`

```json
{ "status": "ACTC", "fullName": "A CUSTOMER", "accountIdentifier": "1234567890" }
```

`fullName` may be null. Then hand off to payments.

## QR flow

1. Scan: `POST /qr-service/client-api/v1/readQR`. Amount is a **string**.

```json
{
  "qrDetails": {
    "counterpartyIdentification": "1234567890",
    "counterpartyName": "A SHOP",
    "amount": "10.00",
    "currencyCode": "MYR",
    "paymentType": "DUITNOW_QR",
    "creditorBankCode": "BMMB",
    "additionalDataFields": []
  }
}
```

2. Receive: `POST /qr-service/client-api/v1/duitnow-qr` with QR type `Static` or `Dynamic` (`DuitNowQRApi.QR_TYPE_STATIC` / `QR_TYPE_DYNAMIC`).

```json
{ "qrCode": "<payload to render>" }
```

## DuitNow ID flow

1. `POST atlas-dis-duitnow-maint-service/client-api/v1/inquiry` → array. Use `accountName`, `proxyType`, `proxyValue`, `proxyStatus`, `bankName`.
2. `GET atlas-dis-duitnow-maint-service/client-api/v1/bankStatus` before register or transfer.
3. `POST atlas-dis-duitnow-maint-service/client-api/v1/register`, `update`, or `transfer`. Success body is empty (`Unit`).

## Errors

HTTP 401 Unauthorized. HTTP 422 Unprocessable Entity on validate, register, update, transfer, and unreadable QR. No shared error envelope.
