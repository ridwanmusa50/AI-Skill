# simplify

Simplify the scoped code by using parallel read-only review agents, then make targeted cleanup fixes yourself.

## Scope Selection

1. If the user provided an explicit scope after `/simplify` (paths, symbols, a diff, or a natural-language area), use that scope.
2. Otherwise, inspect local changes with both unstaged and staged diffs:
```bash
git diff --no-color
git diff --cached --no-color
```
3. If there is no local diff, fall back to concrete files/symbols from the conversation, then `git show --stat --patch --no-color HEAD`.
4. Preserve unrelated user changes. Do not broaden scope unless needed to understand existing patterns.

## Subagents

Launch **three** readonly subagents in parallel (same model as parent). Pass the full combined diff when possible.

1. **Code quality** — low-info comments, one-off helpers, nullable sprawl, unnecessary abstraction, duplicated/derived state, dead code.
2. **Performance** — main-thread work, repeated work in render paths, uncached expensive ops, N+1 I/O.
3. **Reuse (Atlas-mandatory)** — before keeping any local helper/formatter/extension, **search in this order**:
   1. `:core:util` (`com.backbase.retail.core.util`, `.../ext`, DialogUtils, formatters, ViewExt, ApiErrorLogger, …)
   2. `:core:ui` (LoadingMaterialButton, design tokens, shared layouts/drawables/custom views)
   3. **Same module / feature** (`utils/`, `ext/`, `common/`, sibling base classes, existing `protected`/`internal`/`public` open helpers)

   Reuse prompt must require findings as:
   `file:line — local helper X — reuse Y from :core:util|:core:ui|module`
   or `PASS`.

   Do **not** treat “only used in this file” as permission to keep a duplicate of a `:core:*` or module API.

## Fixing

Aggregate findings. Prefer migrate-to-existing over new local helpers. Skip large refactors that need user confirmation; list them in the summary.

Also follow `.cursor/rules/22-core-shared-packages.mdc`.
