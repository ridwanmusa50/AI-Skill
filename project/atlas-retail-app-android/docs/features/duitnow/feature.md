# Feature: DuitNow

Slug: duitnow
Status: Draft
Ticket: —
Design tool: TBD (Figma / FigCraft — set by design-spec)
Global design system: [docs/design-system.md](../../design-system.md)
API board tool: pending

## Artifacts
| Artifact | Link | Status | Updated |
|---|---|---|---|
| API spec (board) | pending — no Figma frames in this import | | |
| API spec mirror | [api/api-spec.md](api/api-spec.md) | Draft | 2026-12-10 |
| API catalog | [api/catalog.json](api/catalog.json) + [docs/api/conventions.json](../../api/conventions.json) | Draft | 2026-12-10 |

## Decisions log
- 2026-12-10: Structure source `project code` — bank list, beneficiary validate, QR read/generate, DuitNow ID, TnC.
- 2026-12-10: Proxy label is `accountName`. `displayName` moved to `docs/features/display-name`. Payment submit is the payments catalog.
- 2026-12-10: SDK rescan. TnC server is `atlas-user-extension-service`. DuitNow ID server is `atlas-dis-duitnow-maint-service`.
