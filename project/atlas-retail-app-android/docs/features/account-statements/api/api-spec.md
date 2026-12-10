# Account statements API

Structure source: project code (`AccountStatementApi`). Auth: Backbase session.

## Flow

1. Download one e-statement: `POST atlas-estatements-service/client-api/estatement/download`. The body is the statement request the screen already collected (account and period). The response is JSON, not raw PDF bytes:

```json
{ "content": "<base64>", "filename": "statement.pdf" }
```

2. Custom export: `GET transaction-manager/client-api/v2/transactions/export?arrangementId={id}&orderBy=checkSerialNumber&exportType=PDF&locale=en_GB` with `Accept: application/pdf`. The body is the PDF bytes. `arrangementId` comes from the account the customer opened.
3. The accounts journey export goes through `transactions-api-v3`: `GET transaction-manager/client-api/v3/transactions/export`. `BMMBTransactionsUseCaseImpl.exportTransactions` delegates to that client. The statement screen uses step 2.

Credit-card e-statement is a different path: `cards.downloadCreditCardStatement`.

## Errors

HTTP 401 Unauthorized. HTTP 404 when the statement file does not exist. No `{ message, data }` wrapper.
