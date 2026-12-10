# Contacts API

Structure source: `gen2-contactmanager-client-2` 1.4.0 `ContactsApi`. The payment journey and the business-contacts module set `serverUri` to `{apiRoot}/contact-manager`. Envelope: raw resource. Auth: Backbase session.

Saved payees on the BMMB favourites screen are the payments catalog (`atlas-custom-payment-favourite-service`), not this contact-manager list.

## Flow

1. `GET contact-manager/client-api/v2/contacts`
2. Open one: `GET contact-manager/client-api/v2/contacts/{id}`
3. Create: `POST contact-manager/client-api/v2/contacts`. Update: `PUT` the same path with `{id}`. Delete: `DELETE`.
4. Filtered search: `POST contact-manager/client-api/v2/contacts/filter`

## Errors

HTTP 401 Unauthorized. HTTP 404 when the contact id is gone. HTTP 422 when create or update fails validation. No `{ message, data }` wrapper.
