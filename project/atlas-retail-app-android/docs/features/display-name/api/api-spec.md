# Display name API

Status: **future**. This is the only spec for `displayName`. The live feature catalogs do not define it.

No update-display-name endpoint exists. Do not invent one from a Figma screen until this spec is approved.

## Where the field already appears

| Surface | Current name to show | `displayName` |
|---|---|---|
| Accounts (`arrangement-manager`) | arrangement `id` until this spec is built | product label, future |
| DuitNow ID inquiry | `accountName` | returned beside it, future |
| Payment order `additions` | `counterPartyName` | future |
| Favourites | `favouriteNickName` | not this field |
| Profile `users/me` | `fullName` | not this field |
| Cards | `productName`, `embossedName` | not this field |
| PFM category / merchant | `included.attributes.name` | not this field |
| Kestrl bootstrap | `firstName`, `lastName` | not this field |

## Not in this version

There is no `PATCH` or `PUT` for display name, and no screen flow. A later pass adds the operation here, then the board, and only then may another feature link to it with `reuses`.
