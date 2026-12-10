---
name: remember
description: Save session context to .cursor/memory.md so the next AI session picks up exactly where you left off. Restore at session start for faster, accurate continuation on Atlas Android work.
---

AI has no memory between sessions. This skill persists **only what the next session needs** — not a transcript.

**Save location:** `.cursor/memory.md` (project-local, version-controllable)

---

## Security Boundary — Never Persist Secrets

Do not copy to memory:

- API keys, tokens, passwords, keystore passwords
- `gradle.properties` credentials (`backbaseRepoPassword`, `kestrlJitPackAuthToken`, etc.)
- User PII (IC numbers, account numbers, phone numbers from test data)
- Session tokens, auth headers, Facet IDs tied to real users

Use redacted placeholders: `[REDACTED_CREDENTIAL]`, `[FLAVOR: develop]`

If unsure — omit or redact.

---

## How to Invoke

**End of session:**
```
/remember save
```

**Start of new session:**
```
/remember restore
```

If `/remember` alone — ask which mode.

---

## Save Mode

### What to capture (Android-specific)

Think: handing off to a colleague who knows Android but wasn't in this session.

**What was built**
- Exact file paths — not "added DuitNow feature"
- Example: "Created `retail/.../journey/movemoney/duitnow_qr/DuitNowQRViewModel.kt`, `fragment_duitnow_qr.xml`, wired in `DuitNowQRModule.kt`"

**Decisions made**
- Module placement (`:retail` vs `:dashboard-journey` vs `:custom-client-collection`)
- Koin scope (global / journey-scoped / dynamic load-unload)
- Navigation (nav graph file, router class)
- API approach (SDK client vs custom `*Api.kt`)
- Test framework (JUnit 4 vs 5 for this module)
- Build flavor used for testing

**Problems solved**
- Non-obvious fixes — e.g. "Koin crash fixed by moving `paymentJourneyModule` from global to journey dynamic load"
- Gradle issues — e.g. "Backbase repo auth required in ~/.gradle/gradle.properties"

**Current state**
- What compiles and passes tests
- What is partial or broken
- Last successful Gradle command

**Next session starts with**
- One specific actionable step — e.g. "Add UseCase unit test in `DuitNowQRUseCaseTest.kt`, then run `./gradlew :retail:testDevelopDebugUnitTest`"

**Open questions**
- Unresolved architecture or product decisions

### What NOT to capture

- Code visible in files (the next session can read the code)
- Rules already in `AGENTS.md`
- Step-by-step build process — only outcomes and decisions
- Secrets (see Security Boundary)

### Safety check

Scan content for credential-like strings before writing.

### Overwrite policy

If `.cursor/memory.md` exists:

```
memory.md already exists.
Current memory covers: [one-line summary].

Overwrite with this session's memory? (yes / no)
```

Only overwrite on explicit **yes**.

### Format

```markdown
# Memory — [Feature or Session Name]

Last updated: [date and time]
Flavor tested: [develop/sit/uat/prod]

## What was built

- [file path] — [what it does]
- [file path] — [what it does]

## Decisions made

- **Module**: [where and why]
- **Koin**: [scope decision]
- **Navigation**: [graph + router]
- **API**: [client used]

## Problems solved

- [Issue] → [Fix applied]

## Current state

- ✅ [What works]
- 🚧 [What is partial]
- ❌ [What is broken]

## Next session starts with

[Specific first action + verify command]

## Open questions

- [Unresolved item]
```

After saving:

```
Memory saved to .cursor/memory.md.
Next session: run /remember restore
```

---

## Restore Mode

### Step 1 — Load context files (in order)

1. `.cursor/memory.md` — session state
2. `AGENTS.md` — project rules (always current)
3. `.cursor/ui-registry.md` — if UI work (may not exist yet)
4. `.cursor/rules/` — if present

Do not scan the entire codebase during restore.

### Step 2 — If no memory found

```
No .cursor/memory.md found.
Either first session or memory was not saved.
Run /remember save at end of session.
```

### Step 3 — Confirm restoration

Do not start building until confirmed:

```
Memory restored. Here is where we are:

**Last session:** [what was built]
**Current state:** [works / partial / broken]
**Decisions locked:** [Koin scope, module, API choice]
**Flavor:** [develop/etc.]
**Next up:** [first action]

Correct? Say yes to continue, or fix anything off.
```

### Step 4 — After confirmation

Proceed with the planned next step. Re-read changed files if memory is >24h old — code may have drifted.

---

## Integration with Other Skills

| When | Skill |
|------|-------|
| Starting new feature | `/remember restore` → `/architect` |
| Build fails mid-session | `/recover` |
| End of session | `/remember save` |
| After UI work | `/imprint` then `/remember save` |
| Feature complete | `/review` then `/remember save` |

---

## The Rule

Every productive session ends with `/remember save`.
Every new session on ongoing work starts with `/remember restore`.

Consistent use = no repeated context gathering = faster, better results.
