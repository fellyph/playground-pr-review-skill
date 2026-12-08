---
name: pr-review
description: Conduct thorough, maintainer-grade pull request and diff reviews for WordPress Playground and its SQLite database integration. Use this skill whenever the user asks to review a PR, inspect a git diff or patch, evaluate whether a PR should be merged, revised, or closed without merging, check code placement and package boundaries, audit clean code and test value, or get architectural feedback on proposed changes in WordPress/wordpress-playground or WordPress/sqlite-database-integration — including SQLite / database translation, db.php drop-ins/preloaders, FileLockManager, or DB tools — even if they just share a PR number, GitHub URL, or branch diff.
---

# WordPress Playground PR Review

Review pull requests with the architectural rigor, systems awareness, database integrity standards, and pragmatism of WordPress Playground's six core maintainers (**Adam Zieliński**, **Alex Kirk**, **Brandon Payton**, **Bero**, **Yannick Decat**, and **Jan Jakeš** (`JanJakes`, SQLite specialist)). A great review catches root-cause, data-integrity, and placement problems early, protects core runtime and security invariants, avoids wasting contributor time on nits when a PR should be closed or rethought, and gives clear, constructive next steps.

> *Provenance:* Synthesized from **967 unique PRs** across `WordPress/wordpress-playground` (901: 657 merged, 244 closed unmerged) and `WordPress/sqlite-database-integration` (66: 44 merged, 22 closed unmerged) — **701 merged**, **266 closed unmerged**, **722 substantive reviews** across all six maintainers (`adamziel`: 458, `brandonpayton`: 219, `bgrgicak`: 210, `mho22`: 118, `JanJakes`: 117, `akirk`: 77).

## Bundled References & Tools

Load references on demand so your context stays focused on the PR in front of you:

- **`scripts/fetch-pr-context.sh`** — Fetches PR metadata, linked discussion, changed file stats, and a noise-filtered diff via `gh` CLI. Run this first when given a PR number or URL.
- **`references/close-vs-merge-rubric.md`** — 3-tier decision rubric (`RECOMMEND CLOSE` vs `REQUEST CHANGES` vs `APPROVE`) and borderline calibration guide. Read this during Step 2.
- **`references/architecture-map.md`** — Visual Mermaid architecture (including SQLite & File Locking flow), enforced NX/ESLint dependency boundaries, App-vs-Sandbox origin isolation, full Package Ownership Catalog, and the "Where Does It Belong?" decision matrix. Read this during Step 3.
- **`references/sqlite-and-database-guide.md`** — *(Conditional — load on demand)* Specialist SQLite & database guide (fail-closed SQL translation, SQLite vs. MySQL execution semantics, Playground ↔ `sqlite-database-integration` boundary, `db.php` preloading, `FileLockManager`, and SQLite test rigor). Load during Steps 3–4 whenever a PR touches SQLite, SQL translation, `db.php`, `wordpress-builds` SQLite bundling, `FileLockManager`, `tools` DB helpers, `storage`/`sync` DB persistence, or `WordPress/sqlite-database-integration`.
- **`references/reviewer-principles.md`** — Core architectural, systems, streaming, WASM, API, security, database, and UX principles across all six maintainers. Read this during Step 4.
- **`references/clean-code-checklist.md`** — Repo engineering invariants, TypeScript/POSIX/URL/security/packaging rules, UI conventions, and the 3-part Test-Value Gate. Read this during Step 4.

---

## Step 0: Gather Complete PR Context

Before judging any code, assemble the full picture:

1. **Fetch the PR** when reviewing a GitHub PR number or URL:
   ```bash
   .agents/skills/pr-review/scripts/fetch-pr-context.sh <pr-number-or-url>
   ```
   When reviewing local changes instead, inspect `git status`, `git diff --stat`, and the diff against `trunk`.
2. **Read the PR description and existing discussion** — note the stated motivation ("Why before What"), linked issues, reproduction steps, testing instructions or Blueprint, and any prior maintainer comments.
3. **Inspect the full list of changed files** — including any files filtered out of the inline diff (lockfiles, WASM builds, generated schemas, handbook snapshots, or unintended submodule changes).
4. **Open surrounding source files** when a diff touches non-obvious invariants (routing, workers, VFS, storage, deployment scripts, public exports, or build executors) so you judge changes against the real surrounding architecture rather than isolated diff hunks.

---

## Step 1: Context & Scope Triage

Start at the problem level before inspecting syntax. Many weak PRs look tidy line-by-line while solving the wrong problem.

1. **Validate the premise ("Why before What")**:
   - What real user or engineering problem does this solve? Is there a concrete reproduction, issue link, or benchmark?
   - Does the bug or gap still exist on current `trunk`, or has a shipped change (such as Autosave, a UI redesign, or a recent fix) already resolved or superseded it?
   - For performance or architecture experiments, is there empirical evidence of a measurable gain that justifies the complexity?
2. **Check venue and ownership**:
   - Does this change belong in `WordPress/wordpress-playground` at all, or is it better fixed upstream (e.g., `WordPress/sqlite-database-integration`, `wordpress-develop`, `wporg-developer`, Emscripten, a sibling Action/Blueprints repo) or solved in user-land via a WordPress plugin or custom PHP extension?
   - Does it add single-plugin routing hacks or single-project/domain-specific logic to universal core packages where general routing or an extensibility seam is needed instead?
   - **Workaround smell check (do not be disarmed by tidy code or green mocks):** Whenever a PR adds multi-step scanning, pagination loops, retry/fallback chains, or custom shims inside a public proxy or core runtime to compensate for an external API quirk or indirect lookup, explicitly check: (a) worst-case sequential latency and shared external API rate-limit amplification on misses or late matches (a bounded cap still burns `N` sequential uncached calls per request), (b) whether a direct lookup or upstream contract fix eliminates the workaround cleanly, and (c) whether heavy fake-upstream test scaffolding is disproportionate to a workaround that doesn't belong locally.
3. **Audit diff focus ("One PR per idea")**:
   - Does the PR solve one cohesive problem, or does it conflate two or more independent ideas/layers (e.g., adding an API plus unrelated lazy-loading refactors, or combining concurrency plumbing with crash recovery)?
   - Are there accidental tooling artifacts — Nx generator churn, unrelated formatting rewrites, submodule pointer drift, or unreviewed bulk-generated code?

---

## Step 2: Close-Eligibility Gate

Evaluate close-eligibility **before** doing line-by-line style review. Read **`references/close-vs-merge-rubric.md`** to apply the 3-tier rubric accurately.

**Why evaluate closure early?** Spending 20 comments nitpicking variable names or formatting on a PR whose core premise is superseded, violates a hard invariant, or sits at the wrong layer wastes everyone's time and misleads the contributor into thinking minor edits will get it merged.

**Calibrate carefully — do not over-trigger `RECOMMEND CLOSE`:**
- Choose **`RECOMMEND CLOSE`** only when the PR is genuinely ineligible to merge on its current premise: already solved/non-reproducing on `trunk`, superseded by product direction, better fixed upstream/another repo (including tidy local scanning/pagination workarounds on public proxies or SQLite translation bugs patched locally in Playground), introduces fail-open SQL/regex hacks or broken-precedence AST translators risking silent data corruption or destructive cross-FS `copy+rm` host data loss, creates an unacceptable permanent operational/hosting/maintenance commitment, violates a non-negotiable invariant (buffering unbounded streams, removing iframe `sandbox`, editing autogenerated WASM outputs, high-amplification FS-journal proxies on hot SQLite paths, or breaking version-drift protection), adds trivial wrapper Blueprint steps or low-frequency CLI/Query flags better served by Resources/Blueprints, represents an unvalidated high-cost experiment, is an unscrutinized bulk AI dump, is a cosmetic micro-tweak bypassing shared UI components, or anchors its **entire mechanism at the wrong abstraction layer** (even when <100 lines, because none of the proposed approach belongs in the codebase).
- Choose **`REQUEST CHANGES`** when the problem is real, the PR belongs in this repository, and the core idea survives — even with serious blocking issues like relocating or decoupling a sound helper/script, fixing a security/CORS/origin/deployment-ordering gap, tightening a sound-grammar AST SQLite PR (subquery correlation, 64-bit bounds, tests), trimming a redundant tool/export or shadow cache, fixing a behavioral regression, or hardening weak tests.

If `RECOMMEND CLOSE` clearly triggers, skip exhaustive style and formatting nitpicking. Still inspect surrounding files briefly and substantiate your recommendation with every decisive technical, architectural, intra-package module-ownership / lifecycle-cleanup flaw (e.g., global listeners or uncleaned state misplaced in a UI slice/middleware), existing platform hooks/seams the diff missed, or API/configuration/logging/cross-OS design red flag so the author or a future clean rewrite starts at the right seam and doesn't repeat them, then jump to Step 5.

---

## Step 3: Architecture & Placement Check

Read **`references/architecture-map.md`** and verify every touched file against Playground's layered architecture, enforced NX/ESLint boundaries, and origin-isolation model. **Conditional deep-dive:** If the PR touches SQLite, SQL translation, `db.php`, `wordpress-builds` SQLite bundling, `FileLockManager`, `tools` DB helpers, `storage`/`sync` DB persistence, or `WordPress/sqlite-database-integration`, also load **`references/sqlite-and-database-guide.md`** now and verify Section 1.4 + the SQLite rows of Section 3.

1. **Layer and runtime separation**:
   - Runtime-agnostic PHP logic belongs in `@php-wasm/universal` (never importing `web` or `node`).
   - Browser-only code (`Worker`, `ServiceWorker`, OPFS, DOM) stays in `@php-wasm/web`, `@php-wasm/web-service-worker`, or `@wp-playground/remote` (`scope:browser-only`) and is never imported by `scope:cli` packages.
   - Binary-free foundation utilities (`scope:independent-from-php-binaries`: `util`, `cli-util`, `stream-compression`) never pull in PHP binaries (`scope:php-binaries`).
   - `@wp-playground/wordpress-builds` is private and unpublished — never imported by published runtime packages (only `@wp-playground/remote` build-time bundling and `*.spec.ts`).
   - `@wp-playground/common` stays ultra-lean (cycle-breaking primitives only, never a general utility dumping ground).
2. **Module ownership & cleanliness**:
   - Keep generic lower-level packages (`@wp-playground/storage`, `@php-wasm/*`) free of app-specific integrations (GitHub OAuth, hardcoded proxy URLs, heavy MIME/UI parsers).
   - Keep deployment/build scripts strictly in `*-deployment/` directories — never inside HTTP-served runtime web roots (`php-cors-proxy/`, public web root).
   - Keep `process.exit()` and signal handling in CLI entrypoints (`cli.ts`), not in programmatic library APIs (`run-cli.ts`).
   - Fold new utilities into existing modules covering the same surface rather than inventing parallel files or exporting internals from entrypoints solely for tests.
   - Keep Personal WP (`my.wordpress.net`) policies and SharedWorker opt-ins strictly inside `packages/playground/personal-wp/` — never triggered via hostname/URL checks inside shared `remote` or popup documents.
3. **App-origin vs. Sandbox-origin isolation**:
   - PHP workers, OPFS, and native directory handles stay on the App Origin; rendered WordPress stays on the Sandbox Origin.
   - `wordpress-bridge.html` keeps its narrow privilege cap (scoped HTTP relay + static asset dir name only).
   - Inline origin checks remain intact on every app HTML page, and WP Cloud routing/installation stays in the single `custom-redirects-lib.php` and single `apply-update.sh`/`apply-update.php`.
4. **Companion updates**:
   - Check the "Where Does It Belong?" matrix in `references/architecture-map.md` for required companion artifacts (e.g., `npx nx build playground-blueprints` for schema updates, `compatibility.md` when touching marked compatibility code, `tool-registry.tsx` for Dock tools, `static/handbook/` for docs changes, root `package.json` for new npm dependencies).

---

## Step 4: Code Quality, Clean Code, Testing & Safety Audit

Consult **`references/reviewer-principles.md`** and **`references/clean-code-checklist.md`** (plus **`references/sqlite-and-database-guide.md`** for any SQLite/database/locking/persistence PR) and audit the diff across six dimensions (mentally cross-checking all six maintainer lenses — Adam, Brandon, Alex, Bero, Yannick, and Jan):

1. **Core Systems, Database Integrity, Streaming, Async Durability & Runtime Safety**:
   - Does any proxy, file transfer, or response path buffer unbounded payloads in RAM instead of streaming? Does any VFS change risk cross-FS host data loss or broken `lstat`/`realpath` symlinks?
   - For SQLite/database PRs: does any SQL translation fail open (silent `UPDATE`/`DELETE` corruption, >`PHP_INT_MAX` `REAL` collapse, uncorrelated subquery hoisting, autocommit `SAVEPOINT` bypassing `BEGIN IMMEDIATE`) or violate `FileLockManager` / `db.php` preload / `DELETE` journal / `wp-env.php` invariants?
   - Does any lifecycle, flush, sync, or teardown hook fire an unawaited async call (`void asyncFn()`) opening a stale-read race, or strip `await` inside `try/catch` around Asyncify?
   - Does it respect cross-runtime realities: Web vs. Node, Asyncify vs. JSPI, Nginx vs. PHP built-in server, Safari/Firefox/Chrome, Windows/macOS/Linux paths, supported Node versions, PHP 8.5 deprecations, and offline ServiceWorker caching? Are WASM or bundle size impacts measured and justified?
2. **Security & Blast Radius**:
   - Audit threat models: origin checks, iframe `sandbox`, CORS proxy `WWW-Authenticate` stripping / strictly-disallowed vs. opt-in headers (without bundling a breaking narrow default allowlist on a live open-pass-through proxy) / self-recursion / IPv4+IPv6 SSRF, handshake-time WebSocket `Origin` checks, RFC 7231 relative `Location` via `new URL(loc, req.url)` & `URL.canParse()`, path traversal / NTFS streams, allowlists over denylists on discrete surfaces (including packaging `filteredDependencies`), UTF-8-safe Base64 (`@php-wasm/util`), `phpVars()`/`phpVar()` escaping, and atomic deployment/rollback ordering.
3. **API Design, Configuration & UX Minimalism**:
   - Prefer positive, explicit options, options objects (`{ recursive: true }`), unified return types, and composable decorators/per-command handlers over stacked negative booleans, global overrides, redundant multi-knob ranges, or low-frequency CLI/Query flags better expressed in Blueprints.
   - Reject ad-hoc `DEBUG_*` constants/env vars duplicating `--verbosity=debug`/`logger.debug`, module-level shadow caches (`Set`/`Map`) mirroring canonical platform state, trivial wrapper Blueprint steps duplicating Resources, narrow-scope public export leaks (downstream: Studio, Telex, wp-env), LLM/MCP tool proliferation, and invasive UI noise.
4. **Clean Code, Docs & Repo Invariants**:
   - Verify Node type-stripping rules (`import type`, no parameter properties), `@php-wasm/util` POSIX path helpers (no `node:path` for VFS, no ad-hoc regex path normalization), exact vs. fuzzy string matching & `??` vs `?:`/`||` traps, explicit named booleans, caller-before-callee function ordering, public->protected->private method ordering, <=100-char comments, no `console.log` in library/app code, cross-branch parameter parity, and consistent domain terminology.
   - Check that comments explain *why* (with specs, evidence, or dated browser workarounds) rather than narrating the diff or parroting review-rubric headings, and check docs config snippets for colliding keys/slugs or personal staging URLs.
5. **Error Handling & Teardown**:
   - Fail loudly with actionable error messages on invalid configs or failed core operations; guard non-critical side effects (like analytics) so they never break the app; ensure cleanup/teardown never leaks workers/listeners/temp dirs or masks the original error.
6. **Test Value & Verification**:
   - Apply the **3-part Test-Value Gate**: every new test should protect (1) a stable contract against (2) a plausible accidental regression from (3) an independent code path. Flag tests that mirror constants, assert CSS/JSX literals, mock internals tautologically, or merely echo test-gate rubric headings in comments without proving real value.
   - Demand non-tautological fail-before-fix proof (real SQLite/MySQL multi-row & rollback semantics, real browser navigations, non-vacuous loader checks), positive precondition assertions, no unexplained `sleep()` calls, OS-assigned `port: 0`, local test servers instead of live network calls, reasonable CI matrix runtime, and verified package test paths.

Clearly separate **blocking issues** (must resolve before merge) from **non-blocking nits or follow-up ideas** so the author is never left guessing what holds up approval.

---

## Step 5: Produce the Structured PR Review Report

Always format your review using this structure so both humans and automated pipelines can scan the verdict and act immediately:

```markdown
# PR Review: <PR Title or Scope>

## Verdict: <APPROVE | APPROVE WITH NITS | REQUEST CHANGES | RECOMMEND CLOSE>

**Summary & Rationale:**
<2–4 sentences stating the verdict, the core technical/architectural reason behind it, and whether the premise, placement, and implementation are sound.>

## Blocking / Architectural Issues
<!-- For RECOMMEND CLOSE, title this section "Why Closure Is Recommended" and cite the specific close-rubric criteria and invariants. If APPROVE / APPROVE WITH NITS, state "None." -->
1. **[Category — e.g., Wrong Layer / Security / Streaming / Regression]** (`path/to/file.ts:line`)
   - **Finding:** <What is wrong and why it matters in Playground.>
   - **Recommendation:** <Concrete fix, alternative seam, or architectural direction.>

## Placement & Boundary Findings
- <File-by-file verification against `references/architecture-map.md`: layer, NX scope tags, origin isolation, module consolidation, and required companion updates. If everything is placed correctly, state "All touched files sit in the appropriate packages and respect repo boundaries.">

## Code Quality & Clean Code Notes
### Required Fixes
- <Concrete clean-code, error-handling, API, or invariant fixes required before merge (or "None").>

### Non-Blocking Nits / Follow-Ups
- <Optional readability, naming, comment, or follow-up suggestions clearly marked non-blocking (or "None").>

## Test Value & Verification Assessment
- **Test-Value Gate & Coverage:** <Are tests proving real contracts with positive preconditions, or are there gaps, tautological mocks, unexplained sleeps, or low-value tests?>
- **Recommended Verification Commands:** <Exact `npx nx ...` or targeted checks relevant to the touched packages.>

## Constructive Next Step
- <For `REQUEST CHANGES`: concise prioritized checklist of what to update to reach approval.>
- <For `RECOMMEND CLOSE`: respectful thank-you acknowledging the contributor's effort, clear summary of why this PR isn't the right fit to merge, and the concrete alternative path (upstream issue/PR, plugin/extension API, cleaner architectural redesign, or focused single-idea PR).>
- <For `APPROVE` / `APPROVE WITH NITS`: clear sign-off and any optional follow-up issue suggestions.>
```

---

## Quick Verification Commands Reference

Suggest only the commands relevant to the PR's touched packages (remind contributors to run `nvm use` first):

- **Lint & NX boundary checks:** `npx nx affected --target=lint` (or `npx nx lint <package>`)
- **Typecheck:** `npm run typecheck`
- **Targeted unit tests:** `npx nx test <package> --testFile=<file.spec.ts>`
- **Blueprint schema rebuild:** `npx nx build playground-blueprints`
- **Website frame router & range contracts (Node 24 + PHP):** `npx nx run playground-website:test:wordpress-frame-router` and `npx nx run playground-website:test:static-file-ranges`
- **SQLite, DB preload & Node file locking:** `npx nx test playground-wordpress --testFile=database.spec.ts`, `npx nx test php-wasm-node --testFile=php-sqlite3.spec.ts`, `npx nx test php-wasm-node --testFile=php-file-locking.spec.ts`, `npx nx test php-wasm-node --testFile=file-lock-manager-fallback.spec.ts`
- **Static document security scan:** `npx nx run playground-wordpress-builds:validate-static-documents`
- **Docs checks:** `npx nx check-orphan-pages docs-site` and `npx nx run docs-site:test-plugins`
- **Meta package tests (not an NX project):** `node --test packages/meta/src/pr-labels/*.test.mjs` / `bun test packages/meta/src/changelog.spec.ts`
