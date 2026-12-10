# PFM API

Structure source: project code (`PfmClientCredentialsApi`, `PfmApiService`). Two hosts.

A category or merchant label is `included[].attributes.name`. Display name is only in `docs/features/display-name`.

## Flow

1. `GET atlas-pfm-service/client-api/v2/init-pfm-info` with the Backbase session. Response includes `apiUrl`, `clientId`, and `clientSecret`. Do not copy those secrets into logs, fixtures, or a board.
2. `POST {apiUrl}/v1/users/token` to get the PFM bearer token. Later calls use that token, not the Backbase session.
3. Transactions, categories, and insights use the PFM host. Keys are snake_case.
4. `DELETE /v1/users/token` when leaving the session.

## Transactions — HTTP 200 OK

`GET /v1/transactions?type=&account_no=&page=1&records_per_page=5&include=category,merchant`

`amount` is an **integer** minor-unit value. `formatted_amount` is the display string. Do not send floats.

```json
{
  "data": [
    {
      "id": "txn-1",
      "type": "transaction",
      "attributes": {
        "clean_description": "GROCER",
        "amount": 2550,
        "currency": "MYR",
        "formatted_amount": "25.50",
        "transaction_datetime": "2026-12-01T02:30:00Z",
        "reference_no": "REF1",
        "running_balance": "100.00"
      },
      "relationships": { "category": { "data": { "id": "cat-1", "type": "category" } } }
    }
  ],
  "links": { "first": null, "last": null, "prev": null, "next": null },
  "meta": { "current_page": 1, "last_page": 1, "per_page": 5, "total": 1, "from": 1, "to": 1 },
  "included": [{ "id": "cat-1", "type": "category", "attributes": { "name": "Groceries", "icon_url": null } }]
}
```

Detail: `GET /v1/transactions/{id}?include=account,category,merchant` returns one `data` object plus `included`. The id comes from the list row.

Change category: `PATCH /v1/transactions/{id}`. Success body is empty.

Search and filters on the list: `search`, `category_ids`, `min_amount`, `max_amount` (integers), `transaction_datetime_from`, `transaction_datetime_to`.

## Insights

| Screen | Call |
|---|---|
| Category breakdown | `GET /v1/spending-insights/categories?account_no&account_type&month` |
| Banner | `GET /v1/spending-insights/accounts/{accountNo}/banner?month` |
| Dismiss | `DELETE` the same banner path |
| Trend | `GET /v1/spending-insights/accounts/{accountNo}/trends?from&to&interval` |

## Errors

HTTP 401 on either host means re-bootstrap. HTTP 404 on an unknown transaction id. HTTP 422 on a bad category patch. This list is not the Atlas raw-array envelope.
