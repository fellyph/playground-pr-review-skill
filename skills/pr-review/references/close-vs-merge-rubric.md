# Close vs. Merge Decision Rubric

Evaluate close-eligibility **before** line-by-line nitpicking. When a pull request cannot or should not be merged on its current premise, nitpicking syntax or naming creates false expectations and wastes both the contributor's and maintainers' time. Equally important, avoid false-positive closure recommendations on valid PRs whose issues can be resolved through focused iteration.

---

## 1. The 3-Tier Decision Gate

| Verdict | When to Choose It | Reviewer Action |
|---|---|---|
| **`RECOMMEND CLOSE`** | The PR's core premise is unviable, superseded, belongs elsewhere, violates a hard invariant with no compatible incremental fix, introduces an unacceptable permanent ops/maintenance burden, or requires a ground-up redesign/split rather than incremental review. | Stop line-by-line nitpicking. Name the violated invariant, existing solution, or better venue clearly; thank the contributor respectfully; and outline the concrete alternative path. |
| **`REQUEST CHANGES`** | The underlying problem is real and belongs in this repo, the general direction is sound (or salvageable within this PR), and the issues — even blocking ones like misplaced modules, security gaps, regressions, weak tests, or API leaks — can be fixed by iterating on the PR. | List blocking issues first with concrete fixes, separate non-blocking nits clearly, and give a prioritized checklist to reach approval. |
| **`APPROVE` / `APPROVE WITH NITS`** | Validated premise, correct package and layer, clean boundaries, sound error handling and streaming/runtime behavior, meaningful tests, and zero hard merge-blockers. | Sign off clearly; mark any minor polish or follow-up ideas as explicitly non-blocking. |

---

## 2. Tier 1 — Strong Close Signals (`RECOMMEND CLOSE`)

Any one of these strong signals — when verified against the codebase and PR context — justifies recommending closure without merging.

### 2.1 Already Solved, Superseded, or Non-Reproducing on `trunk`
- The bug no longer reproduces on latest `trunk` or the latest released CLI/package version.
- Shipped product behavior invalidates the premise — for example, adding a `beforeunload` warning for temporary sites when Playground already autosaves sites by default (remaining unsaved flows are bugs to fix, not reasons for an unreliable modal).
- A UI redesign, runtime retirement, or a cleaner sibling PR already covers the need.

### 2.2 Violates a Hard Architectural, Performance, or Security Invariant
- **Unbounded memory buffering in streaming paths**: Buffering full HTTP request/response bodies, large exports, or gigabyte-scale datasets in RAM where streaming is mandatory (proxies, file sync, large imports).
- **Undermining isolation or version-drift boundaries**: Bypassing App-vs-Sandbox origin isolation, exposing privileged PHP/FS APIs to the sandbox bridge, or adding global mutable allowlists that defeat client/remote version-drift checks when a same-origin or explicitly scoped opt-in exists.
- **Single-project hacks in core**: Adding logic specific to one external project, classroom, or website into core Playground packages instead of designing a general extensibility seam.
- **Unbudgeted WASM / bundle bloat**: Statically baking large C libraries or niche PHP extensions into default web WASM binaries when dynamic side-module loading or external custom extensions should be used.
- **Broken cross-platform / protocol assumptions**: Changes that ignore IPv4/IPv6 dual-stack binding differences (e.g., blindly swapping `127.0.0.1` for `localhost`), cross-origin iframe engagement rules, or browser ServiceWorker/OPFS constraints.

### 2.3 Fundamentally Wrong Abstraction Layer / Masks the Root Cause
- The PR papers over a defect in a lower-level subsystem (VFS/PROXYFS, filesystem journaling, dependency resolution, worker pooling, or React state synchronization) by adding special-case workarounds in a higher-level caller or build manifest.
- The patch silences a symptom or warning without diagnosing why the faulty state occurs, or introduces coupling across package/runtime versions that will break legitimate downstream consumers.
- **Diff size does not excuse a wrong-layer mechanism:** Even a small (<100-line) caller-side workaround warrants `RECOMMEND CLOSE` when fixing the problem properly requires discarding the current approach entirely and redesigning event delegation, proxying, or ownership at the underlying subsystem — distinct from relocating an intact helper (`REQUEST CHANGES`).

### 2.4 Unacceptable Permanent Operational, Hosting, or Maintenance Burden
- Even if the code is clean and addresses a real external need, merging it commits the Playground team to indefinite infrastructure hosting, monitoring, backwards-compatibility guarantees, or fragile toolchain plumbing (e.g., publishing new versioned runtime CDN artifacts on `playground.wordpress.net`, maintaining complex CJS/ESM runtime shims for a specific test runner's non-standard VM mode, maintaining brittle header/content-type allowlists, or adopting a heavy custom token/design-system layer without dedicated maintenance ownership).
- The maintenance and cognitive cost clearly outweighs the narrow benefit.

### 2.5 Unvalidated Premise or Unmeasured Performance Optimization
- Claims a speedup or reliability win while adding significant cross-OS complexity (TLS certificates, new protocols, extra worker orchestration), yet provides no benchmark numbers or empirical evidence that the suspected bottleneck is real or that the patch measurably improves it.
- Lacks reproduction steps, background context, or verification that the diagnosed cause actually triggers the reported issue.

### 2.6 Better Solved Upstream, in Another Repo, or via User-Land Extensibility
- Adds complex local workaround logic (such as multi-page API pagination, multi-step scanning, retry/fallback chains, or custom markup shims) for a quirk that is cleaner to fix upstream in WordPress Core (`wordpress-develop`), `wporg-developer`, or an upstream dependency.
- **"Tidy Local Workaround" & Public-Proxy Cost Gate:** Do not let clean code, a bounded loop cap, or green mocked tests bypass this check. When a public proxy or shared download/service path loops through external API pages or indirect lookups:
  - Compute **worst-case sequential latency and shared API rate-limit amplification** on misses or late matches (a hard cap of `N` sequential uncached external requests per incoming call is still slow and rate-limit-hostile on a public endpoint).
  - Ask whether a **direct lookup** (by ID, filename, or commit) or an **upstream contract fix** eliminates the workaround altogether.
  - Check **mocking proportionality**: if a small local workaround requires heavy custom fake-upstream test scaffolding, treat that as a smell that the logic may not belong locally.
- Duplicates tooling that belongs in a dedicated repository (e.g., `WordPress/blueprints` for PHP Blueprints v2 or `WordPress/action-wp-playground-pr-preview` for reusable preview actions).
- Hardcodes behavior (like suppressing WordPress housekeeping endpoints or bundling niche profilers) that users can already configure via a WordPress plugin, `wp-config` constant, or the external custom PHP extensions loader.

### 2.7 Unscrutinized AI-Generated Dump, Polluted Diff, or Monolithic Multi-Idea Scope
- Bulk AI-generated changes where no human took ownership of design decisions (hallucinated CLI flags or unnecessary multi-knob min/max ranges that conflict with existing conventions, ad-hoc `DEBUG_*` switches duplicating existing CLI verbosity/logging, duplicate CI workflows already covered by `ci.yml`, out-of-context diff-narration or rubric-parroting comments, or tens of thousands of unreviewed lines).
- Severely polluted branches (dozens of accidental Nx generator, formatting, or unrelated linted files for a 1-file fix) where starting from a clean branch is faster and safer than untangling the diff.
- Monolithic PRs bundling two or more independent ideas or spanning many architectural layers at once — these should be closed/split into focused, independently reviewable stacked PRs ("one PR per idea").

### 2.8 Cosmetic Micro-Tweaks Bypassing Design Strategy or Net-Negative UX Noise
- One-off styling tweaks (like adjusting border-radius on a single custom `<button>`) that diverge from neighboring controls instead of migrating toward shared `@wordpress/components` primitives.
- UI additions that interrupt or harass users without clear benefit (invasive banners, unnecessary update confirmation toasts, or flashing loading tips caused by duplicate progress indicators).

---

## 3. Tier 2 — Request Changes / Iterate Signals (`REQUEST CHANGES`)

Do **not** recommend closing a PR when the underlying goal is valid and belongs in this repo, even if the current patch has serious blocking issues. Request changes instead when you see:

- **Fixable placement or consolidation mistakes**: A helper was added to a CLI entrypoint or a new parallel file when it belongs in an existing `@php-wasm/universal` module, or app-specific config (such as OAuth headers or a proxy URL) leaked into a generic package like `@wp-playground/storage` and can be injected via a callback/option instead.
- **Fixable security, deployment, or origin gaps on a valid feature**: A build/deploy helper was accidentally placed inside an HTTP-served directory and needs to move to `*-deployment/`, a deploy script needs atomic swap ordering, a validation helper needs clearer allowlist semantics, or an HTML entrypoint is missing an origin guard.
- **Fixable API surface or bloat issues**: Unneeded public exports, an extra LLM/MCP tool that can be handled by improving guidance on an existing tool, inline PHP that can be simplified into JS, or stacked negative flags that can become a single positive option.
- **Behavioral regressions or edge-case bugs**: A refactor accidentally dropped an option, broke output ordering, used `atob`/`btoa` on UTF-8 data, missed a PHP 8.5 deprecation guard, or broke Windows path handling.
- **Clean-code and test-value defects**: Out-of-context comments, trivial constant-mirroring unit tests, tautological mocks, missing positive precondition assertions, unnecessary single-use wrapper helpers, or premature micro-code-splitting that causes UI flicker.
- **Missing companion artifacts**: Forgot to rebuild `blueprint-schema.json`, update `compatibility.md`, regenerate `static/handbook/`, or move an npm dependency to root `package.json`.

---

## 4. Borderline Calibration Guide

Use this quick comparison whenever a PR sits near the line between `RECOMMEND CLOSE` and `REQUEST CHANGES`:

| Situation | `REQUEST CHANGES` (Iterate Here) | `RECOMMEND CLOSE` (Close & Redirect) |
|---|---|---|
| **File relocation / decoupling vs. wrong-layer mechanism** | The *mechanism itself is sound* and most of the logic survives, but it needs moving or decoupling within this repo (e.g., moving a helper from `cli` to `universal`, moving a deploy helper from `php-cors-proxy/` to `php-cors-proxy-deployment/`, or injecting app auth/URLs via callback into `storage`). | The *entire diff's mechanism* operates at the wrong abstraction layer (e.g., hooking a high-level caller/endpoint to patch around a lower-level subsystem's missing event delegation, proxying, or ownership invariant) — **even if the diff is small (<100 lines)** — because none of the proposed approach belongs in the codebase and it must be redesigned at the owning subsystem. |
| **Tidy local workaround / public-proxy shim** | The fix genuinely belongs locally in this repo and only needs caching, cleaner error handling, or tighter validation. | Cleanly written multi-step scanning, pagination, or retry workaround in a public proxy or core runtime that amplifies sequential latency or shared API rate limits when an upstream fix or direct lookup avoids the workaround cleanly. |
| **Architectural flaw / API excess** | Core design is right, but one piece leaks implementation details, adds a redundant tool/export, or uses an awkward helper/flag. | The entire approach masks a root cause, commits the team to permanent hosting/ops maintenance, or belongs upstream / in another repo. |
| **Performance or streaming bug** | A valid feature buffers one intermediate step that can straightforwardly be switched to a stream in-place. | The PR's entire design relies on buffering unbounded proxy/transfer bodies, OR it is a complex performance experiment with no proven gain. |
| **AI-assisted code** | Human-owned feature with a few AI-style comments, unnecessary helpers, or low-value unit tests that can be stripped cleanly. | Unreviewed bulk AI dump, duplicate workflow, or LLM-invented architecture/flags/debug switches with no human rationale or reproduction. |
| **Multi-topic PR** | Small incidental cleanup that can be reverted in 1 commit to keep the PR focused. | Two+ full independent features or a massive multi-layer stack that cannot be meaningfully reviewed as a single unit. |
| **UI / UX change** | Real UX improvement needing component reuse, ARIA fixes, or removal of a redundant banner/control. | Pure micro-tweak bypassing `@wordpress/components` migration, or a feature (like `beforeunload`) whose core UX premise is broken/superseded. |

---

## 5. How to Deliver a Close Recommendation

Maintainers close PRs firmly on technical grounds while staying genuinely respectful and helpful:

1. **Lead with clarity and appreciation**: Thank the contributor for the effort and clearly state that you recommend closing the PR rather than iterating on it.
2. **Name the exact reason**: Point to the specific invariant, root-cause layer, already-shipped feature, maintenance commitment, or upstream constraint — never leave it vague ("not a good fit").
3. **Give a concrete alternative**:
   - Point to the upstream repository or existing issue if the fix belongs upstream.
   - Suggest the plugin, `wp-config` constant, or custom extension API if user-land configuration solves it.
   - Sketch the cleaner abstraction seam or stacked PR split if the underlying problem is still worth solving in a fresh PR.
4. **Skip style nits, but preserve concrete design red flags**: Don't bury a close recommendation under 15 minor formatting comments, yet still concisely note every substantive API, configuration-knob, logging, or cross-OS design flaw (such as redundant min/max flags or bespoke debug toggles reinventing existing logging) so a future rewrite doesn't repeat them.
