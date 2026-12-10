---
name: Login failed intermittent
overview: The race fix is already on dev-master, but AUTH_LOGIN_FAILED still appears because it is a catch-all for any createUser failure, and a few remaining cold-start bugs can still make login fail intermittently.
todos:
  - id: surface-real-error
    content: Map createUser failures to real ApiResponse / rich additionalInfo instead of blank AUTH_LOGIN_FAILED catch-all
    status: completed
  - id: harden-time-sync
    content: Always refresh status before createUser; fix offset RTT skew; stable GMT Date for HMAC
    status: completed
  - id: fix-x-user-id
    content: Omit X-User-Id when HudHudSDK.id is null (stop sending literal null)
    status: completed
  - id: verify-failing-run
    content: Reproduce once and confirm HTTP/Faith code + reduced intermittent failures
    status: completed
isProject: false
---

# Intermittent AUTH_LOGIN_FAILED after time-sync fix

## What you are seeing (plain language)

The earlier fix made sure the app **gets the correct server time before logging in**. That part is already on `dev-master` (`51094f9e`).

`AUTH_LOGIN_FAILED` does **not** mean “the old race happened again.” It means: **“create user / login did not succeed”** — for any reason (network, auth signature, server rejection, timeout). The SDK then labels almost all of those as the same error, so it *looks* like one bug when several causes are possible.

```mermaid
flowchart TD
  host[Host calls initialiseAndLogin]
  status["GET /v1/status sets time offset"]
  create["POST createUser"]
  ok[Login success]
  failAny[Any createUser failure]
  authLabel[Reports AUTH_LOGIN_FAILED]

  host --> status --> create
  create --> ok
  create --> failAny --> authLabel
```

## Why it can still happen “sometimes”

From code review of [`HudhudSdk.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/HudhudSdk.kt), [`BasicAuthInterceptor.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/aether/interceptor/BasicAuthInterceptor.kt), and [`GenerateSignature.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/aether/GenerateSignature.kt):

1. **Catch-all masking** — `performLogin` maps every non-success `createUser` result to `AUTH_LOGIN_FAILED` with `"createUser returned non-success response"`, even after `callApi` already reported the real HTTP/Faith code. So you often see the generic label twice and lose clarity.
2. **Stale time offset** — if `server_TimeOffSet` is already set in-process, status is skipped. A long-lived process + device clock correction can leave a bad offset.
3. **Offset includes network delay** — client time is captured *before* the status HTTP call, then compared to server time in the body. Slow networks inflate the offset and can push signatures outside the server’s allowed window intermittently.
4. **`X-User-Id: null` on first login** — interceptor always sends `HudHudSDK.id.toString()`; before `createUser` succeeds, `id` is `null`, so the header is the literal `"null"`. Backend may reject that inconsistently.
5. **Status itself is signed** — if the phone clock is far off, `/v1/status` can fail first (`SDK_SERVER_TIME_SYNC_FAILED`). If status somehow succeeds with a bad/partial path and createUser fails, you still land on `AUTH_LOGIN_FAILED`.

## Plan (concrete)

### 1. Stop hiding the real cause
In `performLogin`, when `createUser` is not `Success`:
- Prefer the **already-mapped** `ApiResponse` type (403 → forbidden / auth, timeout → timeout, etc.).
- Keep `AUTH_LOGIN_FAILED` only for true auth/business login failures, or keep it but put **HTTP code + Faith body snippet** into `additionalInfo`.
- Avoid double-reporting the same failure as two different codes when possible.

### 2. Harden time sync before every login
In `initialiseAndLogin` / `login`:
- Always refresh status before `createUser` (clear or ignore cached `server_TimeOffSet` for this gate).
- Compute offset using time taken **around** the status response (or response `Date` header) so RTT does not dominate.
- Use a stable RFC-1123 GMT date string for signing (`EEE, dd MMM yyyy HH:mm:ss 'GMT'`) so format does not vary by formatter/`O` quirks.

### 3. Fix first-login header
In `BasicAuthInterceptor`, omit `X-User-Id` when `HudHudSDK.id` is null (or send the host-provided user id only after it is known). Do not send the string `"null"`.

### 4. Verify with one failing run
Reproduce once with failure-only HTTP logs and confirm:
- Faith / HTTP code on `createUser`
- Whether `additionalInfo` now shows the real reason
- Whether failures drop after steps 2–3

## Files to change
- [`hudhudsdk/.../HudhudSdk.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/HudhudSdk.kt) — status gate, offset calc, `performLogin` error mapping
- [`hudhudsdk/.../GenerateSignature.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/aether/GenerateSignature.kt) — GMT date format
- [`hudhudsdk/.../BasicAuthInterceptor.kt`](hudhudsdk/src/main/java/io/kestrl/hud/sdk/aether/interceptor/BasicAuthInterceptor.kt) — skip null `X-User-Id`

## Out of scope
- Dhikr MVI / other first-install UI races
- Backend Faith API changes

## Success criteria
- Intermittent login no longer fails solely due to stale/RTT-skewed offset or `"null"` user header
- When login still fails, logs/`additionalInfo` show the **real** HTTP/Faith reason instead of only a blank `AUTH_LOGIN_FAILED`
