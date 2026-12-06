# Core Maintainer Review Principles

These principles synthesize the engineering judgment, systems thinking, and review values consistently applied across WordPress Playground's core maintainers (Adam Zielinski, Alex Kirk, Brandon Payton, Berislav "Bero" Grgicak, and Yannick Decat). Use them during Step 4 to look beyond syntax and catch the structural, runtime, security, and UX issues that matter most in this codebase.

---

## 1. Systems & Abstraction Rigor

### Fix Root Causes at the Right Layer
When a bug shows up in a worker endpoint, build script, or React component, resist patching around it at the symptom site. Ask which layer actually owns the invariant:
- **VFS & filesystem ownership**: Treat PHP-WASM's VFS (`MEMFS`, `PROXYFS`, `NODEFS`, OPFS journaling) like an OS filesystem. Fix broken syscalls (e.g., missing `mmap` in `PROXYFS`) or event delegation at the VFS/proxy layer rather than reading raw storage behind the VFS's back or adding special-case secondary-instance workarounds in callers.
- **Build & dependency issues**: Never hide mismatched package versions with runtime compatibility shims or blind manifest stripping that can break packages re-exporting types. Diagnose why duplicate versions entered the dependency graph in the first place.
- **State & React reactivity**: Question forced remount keys (`key={counter}`) or redundant local sync flags. React should reflect canonical state; if it doesn't, fix the underlying state bug rather than papering over it.

### Collapse Dichotomies and Protect Main Data Flows
- **Fewer code paths beat parallel branches**: Whenever Asyncify vs. JSPI, Web vs. Node, or primary vs. secondary workers can share one clean path without hurting performance, prefer the single unified path. Every dichotomy multiplies testing and debugging cost.
- **Keep hot paths readable**: Human attention is scarce. Isolate niche or legacy compatibility blocks (such as PHP 5.2 or legacy WordPress adapters) cleanly behind dedicated adapters so maintainers don't have to wade through them when reading Playground's core boot or request flows.
- **Encapsulate lifetimes & audit async durability windows**: Never design a pool or resource API that forces callers to manually guard operation lifetimes. Whenever a diff fires an unawaited async call (`void asyncFn()`, background flush, or detached promise) inside a request completion, sync, or teardown hook, explicitly check whether callers, concurrent workers, or subsequent reads/exports can race and observe stale or partially flushed state, and whether ordering, error handling, and retry belong inside the owning subsystem rather than an ad-hoc caller hook.
- **Avoid shared mutable global state**: Scope configuration to the call site (e.g., an option on `startPlaygroundWeb()`) rather than adding module-level global mutators that silently affect unrelated callers.
- **Respect server vs. client protocol boundaries**: Keep HTTP request handlers (`PHPRequestHandler`) faithful to server semantics — cookies and automatic redirect-following belong in client/middleware layers so multi-user sessions and `Set-Cookie` + `302` responses behave accurately.

---

## 2. Runtime, Streaming, WASM & Cross-Platform Reality

### Stream Everything Unbounded & Guard Public-Proxy Quotas
Proxies, file exports/imports, WXR processing, and large HTTP transfers can handle hundreds of megabytes or gigabytes in both browsers and Node. Buffering entire request or response bodies in RAM is a hard blocker — always stream inputs and outputs (e.g., `runStream`, `ReadableStream`/`WritableStream`, streaming curl/tar) and consider crash recovery / re-entrancy for massive transfers. On shared public proxies and download endpoints, also compute worst-case sequential external HTTP round-trips and shared API rate-limit burn: capping a pagination or scan loop at `N` uncached requests still creates high tail latency and rate-limit amplification on misses or late matches when a direct lookup or upstream fix would avoid the loop.

### Think Across Every Target Environment
A fix that works on macOS Chrome against local Vite often breaks elsewhere. Actively check:
- **Web vs. Node & Asyncify vs. JSPI**: Does a C/Emscripten change bloat Asyncify binaries unnecessarily (gate JSPI-only ABI exports on `WITH_JSPI=yes`)? Did C changes include updated WASM rebuilds? Does WASM memory growth invalidate cached `HEAP*` typed array views?
- **Server & network differences**: `php -S` vs. Nginx chunked transfer behavior; IPv4 `127.0.0.1` vs. IPv6 `::1` when using `localhost`; offline ServiceWorker caching of dynamically fetched assets or split chunks.
- **Cross-browser quirks**: Safari and Firefox `Request` body streaming support, Safari ServiceWorker partition behavior, and cross-origin iframe user-engagement rules.
- **Cross-OS filesystem & Node versions**: Windows path handling (avoid `new URL(rel, import.meta.url)` path bugs and `node:path` for VFS), Windows NTFS alternate data streams (`file.php::$DATA`), macOS Unicode normalization, Electron `cwd === '/'`, and supported runtime Node versions (remember `.nvmrc` is the dev version, while published packages may support older LTS releases).
- **PHP version compatibility**: Guard deprecated PHP functions across supported versions (e.g., PHP 8.5 `curl_close` deprecation) and ensure Web/Node `load-runtime.ts` guards stay consistent.

### Guard Bundle & WASM Budgets Pragmatically
Measure real byte impact before adding dependencies or C libraries to web builds:
- Reject large static WASM additions when dynamic `SIDE_MODULE` / custom extension loading or on-demand lazy loading avoids frontloading megabytes for every visitor.
- Conversely, reject premature micro-code-splitting that shaves 30–50 KB next to a 25 MB PHP binary while introducing visible modal loading flicker or offline-mode cache gaps.

---

## 3. API Design, Extensibility & Repo Hygiene

### Positive, Minimal, Self-Explanatory APIs & Configuration
- **Positive explicit options over stacked negative flags or redundant knobs**: Prefer one explicit enum or single numeric option with a sensible default (e.g., `--wordpress-install-mode` or `--verbosity=quiet|normal|debug`) over multiple negative booleans (`--skip-a`, `--skip-b`), contradictory pairs (`--quiet --verbose`), implicit `undefined` meaning `"auto"`, or unnecessary multi-knob ranges/heuristics (such as paired min/max flags driven by fragile OS heuristics when a single explicit value or fixed default suffices).
- **Reuse existing verbosity & logging plumbing**: Reject ad-hoc `DEBUG_*` constants, env vars, or bespoke debug toggles when the repo already has CLI verbosity flags (`--verbosity=debug`) and structured logger methods (`logger.debug`).
- **Narrow public exports & hide implementation details**: Every public export is a long-term compatibility contract for downstream consumers like **Studio**, **Telex**, and **wp-env**. Don't leak internal storage mechanisms (e.g., naming a generic saved-sites API after OPFS), don't export Blueprint v1 internals slated for removal, and apply YAGNI before exposing new helpers.
- **Keep core general**: Never merge single-project hacks into core packages. Ask what general extensibility seam (hook, option callback, custom extension API, or plugin) lets consumers achieve their goal cleanly.
- **Protect LLM context budgets in MCP / AI integrations**: Every additional MCP tool adds permanent token overhead to agent prompts. Before adding a new tool, check whether steering an existing general tool (e.g., REST/request tooling with field filtering) solves the use case cleanly.
- **Minimize inline PHP when JS suffices**: Prefer clean TypeScript/JavaScript over embedding large inline PHP strings when the runtime already exposes the needed capability.
- **Separate CLI entrypoints from programmatic libraries**: Keep `process.exit()` and signal handlers strictly in `cli.ts`; `run-cli.ts` is a reusable library API that returns structured exit results or throws cleanly without crashing callers — while preserving friendly CLI error output (no raw stack traces for expected errors like `EADDRINUSE`).
- **Keep lower-level packages lean and generic**: Emit raw bytes (`Uint8Array`) or accept injected header callbacks rather than pulling email parsers, OAuth clients, or hardcoded proxy URLs into `@php-wasm/*` or `@wp-playground/storage`.

---

## 4. Security, Blast Radius & Atomic Operations

- **Keep build/deploy scripts off the public web**: Scripts that generate config, deploy releases, or manipulate server state belong in `*-deployment/` directories — never inside HTTP-served directories like `php-cors-proxy/` or the web root.
- **Require atomic deployments and rollbacks**: Reject non-atomic sync/delete windows or multi-step updates that can leave a production host half-updated or broken mid-deploy.
- **Audit threat models and blast radius**: Question overly broad localhost/loopback permissions on `playground.wordpress.net`, unauthenticated local MCP/HTTP servers, prompt-injection or missing command allowlists, and standalone HTML pages missing inline origin guards.
- **Spec-faithful parsing & allowlists**: Prefer allowlists over denylists for filenames, origins, and commands. Never parse PHP with regexes (breaks on minified code and `.phar` archives), never use `atob`/`btoa` on arbitrary strings (corrupts/throws on UTF-8), and never silently "normalize" malformed inputs in ways that mask real corruption.

---

## 5. User-Centric UX Minimalism & Upstream Stewardship

- **Anti-UI-noise**: Prefer automatic, seamless behavior or subtle ambient indicators (like a quiet notification dot) over interrupting users with decision toasts, intrusive banners, duplicate bars, or unreliable `beforeunload` confirmation dialogs.
- **Preserve user mental models & web server defaults**: Request routing should match real Apache/Nginx and default WordPress permalink behavior (e.g., don't accidentally match `/test.php/index.js` as a `.php/` execution path or break missing-file routing to `/index.php`). Preserve URL refresh expectations, protect unsaved user work during upgrades, and reuse `@wordpress/components` primitives instead of one-off custom styling.
- **Accessibility by standards**: Catch real HTML/ARIA spec bugs (such as putting `aria-label` on a `<label>` element) and check visual changes with before/after screenshots.
- **Upstream-first mindset**: Before landing a local workaround for a WordPress Core, WP.org handbook, or sibling-repo quirk, ask whether fixing it upstream eliminates the complexity permanently.

---

## 6. Code Clarity, Durable Context & Pragmatic Review

- **Clarity over unnecessary indirection**: Inline trivial single-use helpers whose names obscure a simple expression (requiring extra clicks to verify what it checks), while rewarding descriptive names on substantial functions whose behavior is crystal clear without reading the body. Prefer early returns over deep `else` nesting or dense compound booleans.
- **Zero synonym drift**: Pick one domain term for a concept and use it consistently across types, files, functions, and docs. Flag confusing parallel variable names (`url`/`uri`/`file`) and mismatched creator vs. setter names.
- **Explicit failures vs. safe side effects**: Core operations and invalid configurations should fail loudly with actionable messages (telling users what failed and what to do next); conversely, non-critical side effects (like analytics) should be guarded in `try/catch` so they never break the app. Ensure teardown cleans up workers/temp directories without masking the original error.
- **Durable comments, zero diff narration or rubric parroting**: Comments should explain *why* (citing specs, RFCs, empirical evidence, or dated browser-workaround expiry links) so they remain useful years after merge. Reject out-of-context AI diff-narration comments ("Architecture improvement..."), comments that duplicate mutable default values from another file, and boilerplate comments that verbatim-echo internal review rubric headings (never treat rubric-parroting docblocks as proof of quality or test value).
- **Human ownership of design decisions**: Watch for unscrutinized LLM-generated code — inconsistent CLI flags, unnecessary range knobs, ad-hoc debug constants bypassing existing loggers, duplicate CI workflows, generic non-Playground docs examples, or unverified technical claims that contradict actual `Dockerfile` flags.
- **Pragmatic shipping**: Once real correctness, architecture, security, and test-value blockers are resolved, separate non-blocking nits or follow-ups clearly so good PRs land without endless bike-shedding.

---

## Maintainer Lenses Quick-Reference

When doing a final pass over a tricky PR, mentally run through all five maintainer lenses:

| Lens | Signature Questions to Ask |
|---|---|
| **Systems & Simplicity** *(Adam)* | Can we collapse two code paths into one? Does this stream at gigabyte scale? Are encoding/parsing specs respected? Is there one clear concept per PR without unnecessary wrapper indirection? |
| **Abstraction, Verification & Safety** *(Brandon)* | Is this at the right architectural layer or masking a root cause? Does every test *prove* its claim with positive preconditions? What is the security/deployment blast radius? Are evidence and workaround dates preserved inline? |
| **UX Minimalism & Ecosystem** *(Alex)* | Does this add UI noise when automatic behavior or a subtle indicator is better? Should this be fixed upstream instead? Does it follow HTML/ARIA standards and stay shippable without scope creep? |
| **Pragmatism, Reuse & Real-World Parity** *(Bero)* | Does this reproduce on latest `trunk` across Safari/Firefox/Windows? Should this be a shared export instead of copied code? Is core staying general (no single-project hacks)? Are MCP/API surfaces staying minimal? |
| **Toolchain, Edge Cases & Consolidation** *(Yannick)* | Should this fold into an existing module instead of a parallel file or test-only export? Are Windows/macOS/PHP 8.5/WASM/Asyncify/JSPI edge cases handled? Are doc snippets verified and diffs free of generator noise? |
