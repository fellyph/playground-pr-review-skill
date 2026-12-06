# Clean Code & Repo Invariants Checklist

Use this checklist during Step 4 to verify mechanical repo standards, clean-code rules, testing rigor, and WordPress Playground invariants.

---

## 1. TypeScript, Build & Packaging Invariants

- [ ] **Explicit type imports** (`@typescript-eslint/consistent-type-imports`): Uses `import type { Foo } from 'bar'` everywhere type-only imports appear (required for Node.js native type stripping).
- [ ] **No constructor parameter properties** (`@typescript-eslint/parameter-properties`): Fields are declared explicitly — no `constructor(private foo: string)` (unsupported by Node.js type stripping).
- [ ] **No unused variables or stray re-exports**: Clean imports, no accidental unused exports inflating the public API surface.
- [ ] **Monorepo dependency placement**: New npm dependencies live in root `package.json` (not leaf package `package.json` files), except explicit `@nx/dependency-checks` packages or `optionalDependencies`.
- [ ] **Optional native file-lock addon**: `fs-ext-extra-prebuilt` remains in `@php-wasm/node`'s `optionalDependencies` (never moved to `dependencies`), preserving the fallback path tested in CI.
- [ ] **Dual ESM + CJS & Node compatibility**: Published packages work in both ESM (`.js`) and CJS (`.cjs`) and respect supported runtime Node versions (not assuming `.nvmrc` dev version only).
- [ ] **No broad `@ts-ignore`**: Uses proper typing or narrowly explained `@ts-expect-error` only when truly unavoidable.

---

## 2. Paths, Encoding, URLs & Safe Primitives

- [ ] **POSIX path helpers only for VFS**: Uses `@php-wasm/util` (`joinPaths`, `dirname`, `basename`, `normalizePath`, `ensureAbsolutePath`, `resolvePathUnder`) or package-local `paths.ts`. Never uses `node:path` for VFS paths.
- [ ] **No ad-hoc regex path normalization**: No invented string-splitting, prefix stripping, traversal regexes, or backslash-rewriting helpers. Preserves valid path bytes (including backslashes) unless an explicit native-path converter requires changing them.
- [ ] **Windows-safe module paths**: Avoids `new URL(relativePath, import.meta.url)` patterns that break on Windows paths.
- [ ] **UTF-8-safe Base64**: Uses `@php-wasm/util` (`encodeStringAsBase64`, `decodeBase64ToString`, `base64ToUint8Array`) instead of `atob()` / `btoa()` (which corrupt or throw on non-ASCII UTF-8). No silent input normalization that masks corrupt data.
- [ ] **Standard URL & allowlist primitives**: Uses `new URL(target, base)` and `URLSearchParams` instead of manual substring slicing; uses character/value allowlists over denylists; never regex-parses PHP source files.
- [ ] **Structured URL/origin matching over dynamic regexes**: For URL, origin, or host allowlists, prefer parsed URL components (`parse_url()` / `new URL()`) and structured prefix/suffix or exact host checks over dynamically compiled runtime regular expressions, and verify exact/wildcard boundary edge cases (scheme, port, bare wildcard, TLD/subdomain boundaries).
- [ ] **PHP version guards**: Handles deprecations across supported PHP versions (e.g., guarding `curl_close()` on PHP `< 8.5`) and keeps Web/Node runtime guards consistent.
- [ ] **Virtual/dynamic config over hardcoded URLs**: Uses `playground.documentRoot` instead of hardcoded `/wordpress`, and virtual/configured URLs (such as `virtual:cors-proxy-url`) instead of hardcoded host strings.

---

## 3. Code Structure, Readability & Diff Hygiene

- [ ] **Explicit named conditions**: When a branch depends on an implicit signal (a path pattern, sentinel, or naming convention), derives one clearly named boolean explaining *why* it holds and reuses it at decision sites.
- [ ] **Function ordering (caller before callee)**: If `A()` calls `B()`, `A()` appears above `B()`.
- [ ] **Method ordering**: `public` -> `protected` -> `private`, while also respecting caller-before-callee ordering.
- [ ] **Control flow clarity**: Prefers sequential early returns over deep `else` blocks or dense compound boolean expressions.
- [ ] **No obfuscating single-use wrappers**: Doesn't wrap simple one-line expressions or `@wordpress/components` primitives in trivial indirection helpers that add clicks without clarity.
- [ ] **No unawaited durability races**: Every fire-and-forget async call (`void asyncFn()`, background flush, or detached promise) in a request, sync, or lifecycle hook is audited for stale-read / export race windows and swallowed failures.
- [ ] **Configuration & logging minimalism**: No redundant multi-knob range flags or fragile OS heuristics where a single explicit option suffices, and no bespoke `DEBUG_*` constants or env vars duplicating existing CLI verbosity/logger APIs (`--verbosity=debug`, `logger.debug`).
- [ ] **Cross-branch parameter & naming parity**: When a function branches on an optional override (such as a custom base URL, host, or mode), both branches are compared side-by-side so query params, flags, and headers stay consistent unless divergence is intentional; paired helpers handling *concrete values* vs. *patterns/templates* use unambiguously contrasting names (e.g., `*_url` vs. `*_pattern`).
- [ ] **Consistent terminology**: Zero synonym drift across types, file names, variables, and UI copy; avoids confusing generic parallel names (`url`/`uri`/`file`).
- [ ] **Module consolidation**: Folds new helpers into existing modules covering the same surface rather than creating parallel files, copying files across packages, or exporting internals solely for tests.
- [ ] **No `console.log` in library/app code**: Permitted only in `*.spec.ts`, `**/bin/**/*`, and explicitly exempted CLI/dev files. When migrating logging (e.g., to `CLIOutput`), completes the migration consistently across the touched area.
- [ ] **Comment length <= 100 characters** (ESLint `comment-length`, URLs ignored).
- [ ] **Minimal, clean diff**: No dead/no-op CSS or code edits, no unnecessary renames/reordering that obscure Git history, no accidental submodule changes or Nx generator churn.

---

## 4. Comments & Documentation Quality

- [ ] **Durable *why* comments**: Non-obvious logic includes *why* with spec/RFC links, empirical evidence, or dated browser-workaround notes so future maintainers know when it can safely be removed.
- [ ] **No diff-narration, rubric parroting, or stale coupling**: No out-of-context AI comments ("Architecture improvement...", "Added helper for PR..."), no verbatim echoes of internal review-rubric headings (treat rubric-parroting comments as boilerplate noise, never as proof of quality), and no comments quoting mutable default values defined elsewhere.
- [ ] **Docs config-snippet copy-paste safety**: When docs/READMEs add a JSON, YAML, or CLI configuration snippet for a new server, target, or environment alongside an existing one, verify it uses a **distinct identifier/slug** (so configuring both side-by-side does not overwrite the existing entry) and uses placeholder domains (e.g., `example.com`) rather than personal staging URLs.
- [ ] **Runnable, accurate docs**: Code snippets run cleanly without deprecated APIs (using streaming APIs like `runStream` / `WritableStream` rather than buffering `stdoutText`), technical claims match actual build flags (`Dockerfile` / Vite config), and localized docs respect official WordPress locale glossaries and preserve placeholders (`%s`, `{name}`).
- [ ] **Handbook & image rules**: Doc screenshots use raw GitHub `trunk` URLs (not relative `/img/...`), `packages/docs/site/static/handbook/` is regenerated when docs or TypeDoc comments change, and no orphan doc pages are introduced.

---

## 5. Testing & The 3-Part Test-Value Gate

Tests are maintenance code — never ask for or approve low-value tests simply because production code changed.

### The 3-Part Test-Value Gate
Before keeping or requesting a test, confirm it concretely names all three:
1. **The stable contract** it protects.
2. **A plausible accidental regression.**
3. **The independent code path** that could cause that regression.

Flag and remove tests that cover:
- Literal JSX or static configuration;
- Copy, CSS classes, visual variants, element counts, or static ordering;
- Exact pixel dimensions or spacing copied from CSS into unit fixtures;
- Presentation-only visibility controlled by an adjacent conditional;
- Constant-mirroring assertions or tautological mocks of internal wiring (e.g., asserting a wrapper calls its own internal implementation);
- Behavior that only changes when someone intentionally reverses a product decision.

### Proof & Reliability Checks
- [ ] **Fail-before-fix proof**: Regression tests actually fail without the PR's fix and pass with it.
- [ ] **Positive precondition assertions**: Before asserting something is absent/excluded/filtered, the test proves it existed or was active beforehand (e.g., confirm file exists in OPFS before asserting exclusion; assert both allowed and rejected cases; inspect actual written config file contents rather than trusting a setter).
- [ ] **No mystery sleeps or flaky timeouts**: Every wait uses deterministic events/conditions — question every hardcoded `sleep()` or arbitrary timeout.
- [ ] **No port races or live internet dependencies**: Tests use OS-assigned `port: 0` (never probe-and-release port checks) and local HTTP/HTTPS servers (never fetching live external GitHub URLs).
- [ ] **Realistic test harnesses & user-visible locators**: Browser behavior is tested in Playwright (not jsdom fetch mocks), targeting visible user-facing UI elements rather than adding test-only DOM nodes.
- [ ] **Mocking proportionality & genuine gate proof**: Treat heavy custom fake-upstream test scaffolding for a small local workaround as a smell that the workaround may not belong locally, and never let comments parroting Test-Value Gate phrasing substitute for evaluating whether the test actually proves a durable contract.
- [ ] **Verified test paths, never skipped, mindful of CI budget**: Check each package's actual test layout (`src/lib/*.spec.ts` vs. `src/test/*.spec.ts` vs. `tests/`) before naming an exact path for recommended tests; failing tests are fixed (never `.skip`ped); slow tests multiplied across the PHP/loader matrix are kept fast.

---

## 6. Website UI, Origin, Storage & Deployment Invariants

- [ ] **Shared UI & Dock registry**: Equivalent controls match adjacent screens using `@wordpress/components` and existing tokens. Dock destinations register in `packages/playground/website/src/components/dock/tool-registry.tsx` (developer tools use `group: 'developer'` + `SiteToolPanelProps` via `site-tool-renderers.tsx`).
- [ ] **Progress states**: `PaneLoading` when an entire Dock pane is unavailable; `InlineProgress` when the surrounding pane stays visible; button spinner only when the button is the sole progress surface; never two spinners for one operation.
- [ ] **Site URL migration safety**: Browser WordPress boots record public base URL in `/wordpress/.playground-site-url`, flush migrated data before saving the record, skip DB rescans when unchanged, and log failures without blocking access so a missing record permits retry.
- [ ] **Fixed dev ports**: Never replaces loopback dev ports (`127.0.0.1:5400` / `4400`, `9500`, `7999`) with auto-selected ports.
- [ ] **Single installer & router**: WP Cloud deployment stays in `apply-update.sh` + `apply-update.php` and routing stays in `custom-redirects-lib.php` (`playground_handle_request()`).
- [ ] **Compatibility markers**: Changes touching marked compatibility code (`PRE_RELEASE_*`, `UNTRACKED_RELEASE_COMPAT`, `RELEASE_BRIDGE_PROTOCOL_COMPAT`, `SHARED_WORKER_NAME_COMPAT`, `PRE_SANDBOX_CDN_COMPAT`) update `packages/playground/website-deployment/wordpress-frame/compatibility.md` and its tests; never delete marked code until documented removal conditions hold, and always preserve portable/dev layouts.
- [ ] **Generated artifact sync**:
  - Blueprint step interfaces changed -> `public/blueprint-schema.json` rebuilt via `npx nx build playground-blueprints`.
  - WordPress static assets changed -> `playground-wordpress-builds:validate-static-documents` passes (no auto-generated hash exceptions, no rewritten upstream bytes).
  - Reprint client bumped -> `src/lib/reprint/release.json` updated with matching SHA-256 via `update-reprint`.
- [ ] **PR metadata**: Follows `.github/PULL_REQUEST_TEMPLATE.md` (motivation/issues, implementation details, testing instructions or Blueprint).
