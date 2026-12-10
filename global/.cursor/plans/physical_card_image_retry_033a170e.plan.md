---
name: Physical card image retry
overview: On both physical-card image surfaces, replace the static fallback drawable with a dimmed card overlay (message + Try again chip). Missing URL or Glide failure shows the overlay; tap retries image load only, with a card skeleton while loading — no mailing-address refetch.
todos:
  - id: layout-include
    content: Add view_physical_cc_image.xml (image + scrim overlay + message/chip) and wire into both layouts
    status: completed
  - id: shared-loader
    content: "Add PhysicalCcImageLoader helper: remote config URL, Glide + RequestListener, skeleton, tap-to-retry image only"
    status: completed
  - id: wire-screens
    content: Call helper from RequestPhysicalCardActivity and CreditCardDetails bottom sheet; remove duplicated loaders
    status: completed
  - id: strings
    content: Add failed-load message string; reuse Try again / btn_retry
    status: completed
isProject: false
---

# Physical card image error overlay + retry

## Decisions locked
- **Scope:** both [`CreditCardRequestPhysicalCardActivity`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/cards/cardsmanagement/creditCard/requestPhysicalCard/CreditCardRequestPhysicalCardActivity.kt) (`iv_physical_cc`) and [`CreditCardDetailsActivity`](retail/src/main/java/com/backbase/modelbank/retailbankingapp/journey/cards/cardsmanagement/creditCard/cardDetails/CreditCardDetailsActivity.kt) bottom sheet (`iv_cc_physical_card`)
- **Visual:** dimmed overlay + centered message + “Try again” chip (same idea as [`card_layout.xml`](retail/src/main/res/layout/card_layout.xml) overlay / middle status)
- **Retry:** reload image only — **do not** call `fetchApplicationData()` / mailing address
- **Loading:** show card skeleton (placeholder art) while Glide loads; hide error overlay during load

## Approach

Extract shared load/retry UI into one include + one helper so the two call sites stay thin.

```mermaid
flowchart TD
  start[loadPhysicalCardImage] --> hasUrl{URL present?}
  hasUrl -->|no| showError[Show overlay + Try again]
  hasUrl -->|yes| showSkeleton[Skeleton placeholder + hide overlay]
  showSkeleton --> glide[Glide load]
  glide -->|success| hideError[Hide overlay show image]
  glide -->|fail| showError
  showError --> tap[User taps card]
  tap --> start
```

### 1. Shared layout include
Add `retail/src/main/res/layout/view_physical_cc_image.xml`:
- Root `FrameLayout` / `ConstraintLayout` matching current image aspect
- `ImageView` for art (`iv_physical_cc_image`) — uses `@drawable/ic_cc_visa_physical` as skeleton/placeholder (existing asset; no new shimmer dependency)
- Overlay `MaterialCardView` scrim (`@color/card_overlay_scrim`) matching `card_layout`
- Centered column: message `TextView` + chip `TextView` (“Try again”) styled like `card_middle_status_*`
- Whole root clickable when in error state

Replace plain `ImageView` in:
- [`activity_credit_card_request_physical_card.xml`](retail/src/main/res/layout/activity_credit_card_request_physical_card.xml) (`iv_physical_cc`)
- [`bottom_sheet_physical_card_delivery_confirmation.xml`](retail/src/main/res/layout/bottom_sheet_physical_card_delivery_confirmation.xml) (`iv_cc_physical_card`)

### 2. Shared helper in `:retail` (cards common)
Add something like `PhysicalCcImageLoader` under `retail/.../cardsmanagement/common/` (or a small `ext` file):
- Reads `ConfigurationHelper.getString(URL_REQUEST_PHYSICAL_CC_IMAGE)`
- Blank/null URL → show error overlay immediately (keep skeleton art under scrim)
- Else Glide with `.placeholder(ic_cc_visa_physical)` + `RequestListener` → on success hide overlay; on fail show overlay
- `onClick` on root when overlay visible → call load again (image only)

Remove duplicated `loadPhysicalCardImage` / Koin `configHelper` from both Activities; call the shared helper from `initView` / bottom-sheet bind.

### 3. Strings
Add in [`retail/.../strings.xml`](retail/src/main/res/values/strings.xml) near other `cc_*` physical strings:
- `cc_physical_card_image_load_failed` — e.g. “Couldn’t load card image”
- Reuse existing `btn_retry` / “Try again” if already suitable (`btn_retry` exists); otherwise `cc_physical_card_image_try_again`

### 4. Out of scope
- Mailing address / `fetchApplicationData` refetch
- ViewModel changes
- New dependencies
- Unit tests for Glide UI (no existing Activity unit pattern for this); no behavior change to request API

## Files to touch
- New: `view_physical_cc_image.xml`, shared loader helper
- Edit: both layouts above, both Activities, `strings.xml`
- Remove private `loadPhysicalCardImage` + unused Glide/config imports from Activities once shared
