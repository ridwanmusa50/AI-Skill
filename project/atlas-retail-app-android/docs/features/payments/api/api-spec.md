# Payments API

Structure source: project code plus `gen2-paymentorder-client-3` 1.0.1 (`PaymentOrdersApi`). Envelope: raw resource. Auth: Backbase session. Paths below include the service name. The RequestBuilder string is the part after the service.

DuitNow lookup (banks, beneficiary, QR, ID) is the **duitnow** catalog. Fraud step-up is the **fms** catalog. Call FMS after validate and before the payment is accepted when the journey requires it.

Favourites use `favouriteNickName` and `counterPartyName`. Payment `displayName` is only in `docs/features/display-name`.

History pagination is the Backbase cursor header `Backbase-Cursor` plus query `from` / `size`, not the PFM `page` / `records_per_page` shape.

## Pay flow

1. Build the order in the app (intrabank, DuitNow transfer, or DuitNow QR).
2. `POST payment-order-service/client-api/v3/payment-orders/validate`. HTTP 422 stops the review screen. The installed client is v3. A form comment that still says v2 is stale.
3. Optional: `POST limit/client-api/v2/limits/consumptions` for remaining daily limit.
4. FMS analyze (see fms). On challenge, stop and collect the answer, then authenticate.
5. `POST payment-order-service/client-api/v3/payment-orders` with header `X_MFA`. HTTP 401 that carries a transaction-signing payload is the challenge. After the user signs, `PUT payment-order-service/client-api/v3/payment-orders/{id}` sends the same order again.
6. Poll `GET payment-order-service/client-api/v3/payment-orders/{id}/progress-status`. `CONFIRMATIONPENDING` or `SENDING` means wait. Any other status loads `GET payment-order-service/client-api/v3/payment-orders/{id}`.

## History

`GET atlas-payment-order-extension/client-api/v3/payment-orders` returns a raw array. This is `HistoryPaymentApi`, not the payment-order-service list. Filters include `status`, `paymentTypeGroup`, `query`, `amountFrom`, `amountTo`, `orderBy`, `direction`, `from`, `size`, `createdByMe`, `originatorArrangementId`, `counterpartyArrangementId`, `executionDateFrom`, `executionDateTo`. Pagination header is `Backbase-Cursor`.

Open one row with `GET payment-order-service/client-api/v3/payment-orders/{id}` using that row's `id`.

Cancel that payment with `POST payment-order-service/client-api/v3/payment-orders/{id}/cancel`. Proof of payment is `POST payment-order-service/client-api/v3/payment-orders/{id}/export` and the body is PDF bytes.

## Scheduled

Service: `atlas-payment-scheduler-service`.

| Step | Call |
|---|---|
| List | `POST atlas-payment-scheduler-service/client-api/v1/schedule/payment-orders/search` |
| Detail | `GET atlas-payment-scheduler-service/client-api/v1/schedule/payment-orders/{id}` |
| Cancel | `POST atlas-payment-scheduler-service/client-api/v1/schedule/payment-orders/cancel` |
| Past runs | `POST atlas-payment-scheduler-service/client-api/v1/schedule/payment-orders/history/search` |
| Export | `POST atlas-payment-scheduler-service/client-api/v1/schedule/payment-orders/history/export` |

## Favourites

Service: `atlas-custom-payment-favourite-service`.

`GET atlas-custom-payment-favourite-service/client-api/v1/favourites?paymentType=&sortBy=&sortOrder=ASC`

```json
{
  "payments": [
    {
      "id": "fav-1",
      "favouriteNickName": "Rent",
      "paymentType": "INTRABANK_TRANSFER",
      "counterPartyName": "A CUSTOMER",
      "counterPartyAccountIdentification": "1234567890",
      "counterPartyAccountSchemeName": "BBAN",
      "instructedAmountCurrencyCode": "MYR",
      "additions": "{}",
      "frequentUsed": 2
    }
  ]
}
```

`additions` on the list item is a **string** of JSON, not an object. Create returns `{ "id": "..." }`. Delete returns an empty body.

## Limits

Global ceiling (`GET limit/client-api/v2/limits/global`): `periodic-limits-bounds.daily` is a string. The JSON key is kebab-case.

Customer limits (`GET atlas-limit-service/client-api/v1/custom-limits/get-customer-limits`):

```json
{
  "coolingOffPeriod": "24",
  "status": "ACTIVE",
  "transacationLimitData": {
    "duitNowTransfer": { "allowedMaxLimit": "5000.00", "limitUUID": "uuid", "userLimit": "1000.00" },
    "duitNowQR": { "allowedMaxLimit": "5000.00", "limitUUID": "uuid", "userLimit": "500.00" },
    "intrabank": { "allowedMaxLimit": "10000.00", "limitUUID": "uuid", "userLimit": "2000.00" }
  }
}
```

The field name `transacationLimitData` is misspelled in the API. Keep that spelling. Amounts here are strings. Save with `POST atlas-limit-service/client-api/v1/cool-down-service/post-custom-limits`.

## Errors

HTTP 401 Unauthorized. HTTP 404 on a missing favourite or payment id. HTTP 422 on validate, cancel, and limit save. No `{ message, errors }` wrapper.
