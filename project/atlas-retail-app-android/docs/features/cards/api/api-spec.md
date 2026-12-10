# Cards API

Structure source: project code (`CardsManagementApi`). Envelope: raw resource (array of `Card` or one object). Auth: Backbase session.

A card row label is `productName`. The name printed on the card is `embossedName`. Display name is only in `docs/features/display-name`.

Detail is not `GET /cards/{id}`. The app POSTs a card id body to `getCardByCardId`.

## Flow

1. Enter debit or credit list (`listDebitCards` / `listCreditCards`).
2. Open one card (`getDebitCard` / `getCreditCard`). Credit detail also loads `getCreditCardAccount` for balances that are null on the list.
3. Lock, status, or PIN uses the matching debit or credit path.
4. Credit only: spending control (POST load, PATCH save), replace, request physical (postal lookup), transactions, refresh, e-statement JSON file, transaction PDF export.

## List — HTTP 200 OK

`GET /atlas-cards-service/client-api/v1/cards` or `GET /atlas-credit-cards-service/client-api/v1/credit-cards`

```json
[
  {
    "cardNo": "************1234",
    "embossedName": "A CUSTOMER",
    "cardType": "CR",
    "status": "A",
    "creditLimit": 800000,
    "availableLimit": 6400.5,
    "productId": "ATLAS_CRDP",
    "instrument": "virtual",
    "productName": "ATLAS CREDIT CARD PLATINUM",
    "outstanding": null,
    "minimumPayment": null,
    "statementBalance": null
  }
]
```

Empty list is `[]` with HTTP 200. Credit-only fields (`applicationStatus`, `outstanding`, `statementDate`, `physicalCreditCardRequest`) are null on debit and often null on the credit list. They are filled on `getCreditCard`.

## Detail — HTTP 200 OK

`POST .../getCardByCardId` body `{ "cardId": "<id from the list row>" }`. Response is still a `Card` array.

## Statements

E-statement download returns JSON, not raw PDF bytes:

```json
{ "content": "<base64>", "filename": "statement.pdf" }
```

Transaction export is `GET /transaction-manager/client-api/v2/transactions/export` with `Accept: application/pdf` (binary).

## Errors

HTTP 401 Unauthorized when the session is missing. HTTP 404 when the card id or postal code does not resolve. The body is not a shared `{ message, errors }` envelope.

## Also wired, not these screens

`RetailCardsManagementModule` also constructs the model-bank clients `cards-presentation-service` (`CardsApi`, `CardProductsApi`, `TravelNoticesApi`) and `card-manager` (`WalletApi`). The BMMB card screens call `CardsManagementApi` on `atlas-cards-service` and `atlas-credit-cards-service`. Those model-bank paths are listed under `wiredServices` in `docs/api/conventions.json`.
