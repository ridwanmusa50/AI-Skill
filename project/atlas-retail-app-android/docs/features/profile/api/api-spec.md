# Profile API

Structure source: project code (`UserProfileApi`, `IslamicApi.getUserPersonalInformation`, `UserCifDetailsApi`, `KillSwitchApi`, `ChangePasscodeApi`). Envelope: raw object. Auth: Backbase session.

The name on the profile is `fullName`. Display name is only in `docs/features/display-name`.

`icNumber` and `mobileNumber` are secrets. Samples below use masks only. Prefer `maskedIcNumber` and `maskedMobileNumber` on screen.

Address keys on the personal profile are kebab-case: `electronic-addresses`, `phone-addresses`, `postal-addresses`.

## Flow

1. `GET /client-api/v2/users/me`

```json
{
  "id": "user-1",
  "externalId": "ext-1",
  "fullName": "A CUSTOMER",
  "legalEntityId": "le-1",
  "legalEntityName": "A CUSTOMER",
  "preferredLanguage": "en",
  "username": "user",
  "additions": {
    "customerType": "INDIVIDUAL",
    "maskedIcNumber": "******-**-1234",
    "maskedMobileNumber": "******1234",
    "occupationLabel": "Engineer",
    "userCIF": "CIF1",
    "nationality": "MY"
  }
}
```

2. Contact and address: `GET user-manager/client-api/v2/users/me/profile` (`fullName`, email list, phone list, postal list).
3. Postal helper: `GET /client-api/v1/getAddressByPostalCode` → `{ "country", "city", "state" }`.
4. Employment pickers: `GET /client-api/v1/employmentDetails` → `occupationList`, `employmentSectorList`, `employerList` (`label` / `code`).
5. Save CIF: `POST /client-api/v1/updateClientDetails`.
6. Kill switch uses the same `users/me` payload, then `POST /client-api/v2/users/identities/{internalId}/status` with `internalId` from that user.
7. After a passcode change: `PUT client-api/v1/updatePasswordChangeDate` (empty body, empty response).
8. Edit contact details on `user-manager` with the `/users/me` paths: `POST` / `PUT` / `DELETE` `.../profile/electronic-addresses`, `phone-addresses`, and `postal-addresses`. Keys are `electronicAddressKey`, `phoneAddressKey`, and `postalAddressKey`. The `{internalId}` variants on the same client are not these screens.
9. Address autocomplete: `GET address-autocomplete/client-api/v1/address`. This is not `lookupPostalCode`.
10. Change password: `POST user-manager/client-api/v2/users/identities/password`.

## Errors

HTTP 401 Unauthorized. HTTP 404 on an unknown postal code. HTTP 422 on CIF update or kill switch. No shared error envelope.
