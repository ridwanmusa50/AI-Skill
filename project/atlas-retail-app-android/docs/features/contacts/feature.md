# Feature: Contacts

Slug: contacts
Status: Draft
Ticket: —
API board tool: pending

## Artifacts
| Artifact | Link | Status | Updated |
|---|---|---|---|
| API spec (board) | pending | | |
| API spec mirror | [api/api-spec.md](api/api-spec.md) | Draft | 2026-12-10 |
| API catalog | [api/catalog.json](api/catalog.json) | Draft | 2026-12-10 |

## Decisions log
- 2026-12-10: SDK rescan. `ContactsApi` from `gen2-contactmanager-client-2` 1.4.0 is constructed for the payment journey and `BusinessContactsModule` on `{apiRoot}/contact-manager`. Atlas Kotlin does not call the methods; the journey AAR does. This catalog records the contact CRUD on that client. Approval, IBAN, and upload paths on the same client are not copied.
