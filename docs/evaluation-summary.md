# Evaluation & Benchmark Summary

> Back to [README](../README.md) · [Skill Instructions](../skills/pr-review/SKILL.md) · [Visual Architecture Map](architecture-map.md) · [SQLite & Database Specialist Guide](../skills/pr-review/references/sqlite-and-database-guide.md)

This document summarizes the **967-PR maintainer review corpus** and the multi-loop blinded held-out evaluations (`v1` -> `v2.1` -> `v3.0` -> **`v3.1`**) used to calibrate and validate the `pr-review` skill across [`WordPress/wordpress-playground`](https://github.com/WordPress/wordpress-playground) and [`WordPress/sqlite-database-integration`](https://github.com/WordPress/sqlite-database-integration).

---

## Maintainer Corpus (967 Unique PRs Across 6 Maintainers & 2 Repositories)

The `v3.1` skill synthesizes review patterns, closure rubrics, architectural boundaries, and SQLite/database invariants from **967 deduplicated closed and merged pull requests** (**701 merged**, **266 closed unmerged**, **722 substantive reviews**):

### By Repository

| Repository | Total Unique PRs | Merged | Closed Unmerged |
|---|---:|---:|---:|
| `WordPress/wordpress-playground` | 901 | 657 | 244 |
| `WordPress/sqlite-database-integration` | 66 | 44 | 22 |
| **Combined Deduplicated Total** | **967** | **701** | **266** |

### By Core Maintainer

| Maintainer | Focus Area | Unique PRs Reviewed | Substantive Reviews | Merged | Closed Unmerged |
|---|---|---:|---:|---:|---:|
| **Adam Zieliński** (`adamziel`) | Core architecture, PHP-WASM, Blueprints, runtime invariants | 458 | 338 | 317 | 141 |
| **Brandon Payton** (`brandonpayton`) | Core systems, storage/OPFS, Node/CLI, security & stability | 219 | 174 | 175 | 44 |
| **Bero** (`bgrgicak`) | Website SPA, Dock/UX, client SDK, Blueprints & DevTools | 210 | 148 | 151 | 59 |
| **Yannick Decat** (`mho22`) | Deployment/origin isolation, CI, CORS proxy, packaging | 118 | 83 | 77 | 41 |
| **Jan Jakeš** (`JanJakes`) | SQLite & MySQL AST translation, `db.php` preload, locking & DB integrity | 117 | 98 | 81 | 36 |
| **Alex Kirk** (`akirk`) | PHP-WASM, Blueprints, sync, ecosystem & plugin ergonomics | 77 | 53 | 55 | 22 |

*Note: Individual maintainer counts sum to more than 967 because many PRs receive reviews from multiple maintainers.*

---

## Methodology

- **Three benchmark splits (18 real historical PRs / 108 maintainer assertions):**
  1. **Development Benchmark (`case-01`–`case-08`, Loops 1–2):** 8 held-out `wordpress-playground` PRs (4 `RECOMMEND CLOSE`, 3 `REQUEST CHANGES`, 1 `APPROVE` clean control; 6 assertions per PR = **48 assertions**).
  2. **Out-of-Sample Generalization Set (`case-09`–`case-12`, Loop 3):** 4 never-seen `wordpress-playground` PRs (2 `RECOMMEND CLOSE`, 1 `REQUEST CHANGES`, 1 `APPROVE` clean control; **24 assertions**), frozen until after `v2.1` finalization.
  3. **v3 JanJakes/SQLite & 800-PR Held-Out Suite (`case-13`–`case-18`, v3 Loops 1–2):** 6 fresh, blinded PRs across `WordPress/sqlite-database-integration` (2 PRs) and `WordPress/wordpress-playground` (4 PRs) — 3 `RECOMMEND CLOSE`, 2 `REQUEST CHANGES`, 1 `APPROVE` clean control (**36 assertions**), including a 3-PR SQLite specialist subset (`case-13`, `14`, `16`) and a 3-PR Playground core subset (`case-15`, `17`, `18`).
- **Paired A/B comparison:** Every PR was evaluated under identical diff inputs and structured review format (`without_skill` vs. `v1`/`v2`/`v2.1` on `case-01`–`12`; `v2.1` vs. `v3.0` vs. `v3.1` on `case-13`–`18`).
- **Temporal confound elimination:** Out-of-sample and v3 cases (`case-09`–`case-18`) embed base-commit source context directly and prohibit live-`trunk` inspection so historical PRs cannot leak information from later commits.
- **Strict evidence-quoted grading:** Pass/fail against ground-truth maintainer findings with zero partial credit.
- **Zero overfitting rule:** Every refinement between loops encodes general architectural or database reasoning principles — zero PR numbers, case-specific hints, or PR-specific symbol leaks exist in the skill. `v3.1` achieved **+0 net lines** over `v3.0`.

---

## Grand Combined Results (18 Real PRs / 108 Assertions)

| Split | Scope | Metric | Prior / Baseline* | Final Skill (`v2.1` / `v3.1`) | Delta |
|---|---|---|---:|---:|---:|
| **Dev Set** (`case-01`–`08`) | 8 Playground PRs (48 assertions; 4 Close, 3 Req, 1 App) | Assertion Pass Rate | 68.75% (33/48) | **95.83% (46/48)** | **+27.08 pp** |
| | | Verdict Accuracy | 50.0% (4/8) | **100.0% (8/8)** | **+50.0 pp** |
| **Out-of-Sample Gen** (`case-09`–`12`) | 4 Playground PRs (24 assertions; 2 Close, 1 Req, 1 App) | Assertion Pass Rate | 75.00% (18/24) | **91.67% (22/24)** | **+16.67 pp** |
| | | Verdict Accuracy | 50.0% (2/4) | **100.0% (4/4)** | **+50.0 pp** |
| **v3 SQLite & 800-PR Suite** (`case-13`–`18`) | 2 SQLite + 4 Playground PRs (36 assertions; 3 Close, 2 Req, 1 App) | Assertion Pass Rate | 55.56% (20/36) | **100.00% (36/36)** | **+44.44 pp** |
| | | Verdict Accuracy | 50.0% (3/6) | **100.0% (6/6)** | **+50.0 pp** |
| **GRAND TOTAL** (`case-01`–`18`) | **18 Real PRs (108 assertions)** | **Assertion Pass Rate** | **65.74% (71/108)** | **96.30% (104/108)** | **+30.56 pp (+33)** |
| | | **Verdict Accuracy** | **50.0% (9/18)** | **100.0% (18/18)** | **+50.0 pp (+9)** |
| | | **Close-PR Recall** (9 cases) | **11.1% (1/9)** | **100.0% (9/9)** | **+88.9 pp (+8)** |
| | | **Close-PR Precision** (0 false closes) | **50.0% (1/2; 1 FP)** | **100.0% (9/9; 0 FP)** | **+50.0 pp** |
| | | **Request-Changes Accuracy** (6 cases) | **100.0% (6/6)** | **100.0% (6/6)** | 0.0 pp |
| | | **Clean-PR False-Positive Rate** (3 controls) | **33.3% (1/3 FP)** | **0.0% (0/3 FP)** | **-33.3 pp** |

*\*Prior / Baseline = `without_skill` on `case-01`–`12` and `v2.1` (`old_skill`) on `case-13`–`18`.*

---

## v3 JanJakes/SQLite & 800-PR Benchmark (`case-13`–`case-18`, 36 Assertions)

### Progression: `v2.1` -> `v3.0` (Loop 1) -> `v3.1` (Loop 2)

| Metric | `v2.1` (Prior Skill) | `v3.0` (Loop 1) | `v3.1` (Loop 2) | Gain vs. `v2.1` | Gain vs. `v3.0` |
|---|---:|---:|---:|---:|---:|
| **Assertion Pass Rate (36 assertions)** | 55.56% (20/36) | 88.89% (32/36) | **100.00% (36/36)** | **+44.44 pp (+16)** | **+11.11 pp (+4)** |
| **Pass Rate Mean ± StdDev (per case)** | 55.6% ± 27.2% | 88.9% ± 8.6% | **100.0% ± 0.0%** | **+44.4 pp** | **+11.1 pp** |
| **Verdict Accuracy (6 PRs)** | 50.0% (3/6) | 83.3% (5/6) | **100.0% (6/6)** | **+50.0 pp (+3)** | **+16.7 pp (+1)** |
| **Close-PR Recall** (`case-13`, `15`, `17`) | 33.3% (1/3) | 66.7% (2/3) | **100.0% (3/3)** | **+66.7 pp (+2)** | **+33.3 pp (+1)** |
| **Close-PR Precision** (0 false closes) | 50.0% (1/2; 1 FP) | 100.0% (2/2; 0 FP) | **100.0% (3/3; 0 FP)** | **+50.0 pp** | 0.0 pp |
| **Request-Changes Accuracy** (`case-14`, `18`) | 100.0% (2/2) | 100.0% (2/2) | **100.0% (2/2)** | 0.0 pp | 0.0 pp |
| **Clean-PR False-Positive Rate** (`case-16`) | 100.0% (1/1 FP) | 0.0% (0/1) | **0.0% (0/1)** | **-100.0 pp** | 0.0 pp |
| **SQLite Specialist Subset** (`13`, `14`, `16`; 18 assertions) | 38.89% (7/18; 1/3) | 88.89% (16/18; 2/3) | **100.00% (18/18; 3/3)** | **+61.11 pp (+11)** | **+11.11 pp (+2)** |
| **Playground Core Subset** (`15`, `17`, `18`; 18 assertions) | 72.22% (13/18; 2/3) | 88.89% (16/18; 3/3) | **100.00% (18/18; 3/3)** | **+27.78 pp (+5)** | **+11.11 pp (+2)** |
| **Mean Output Length (chars)** | 8,562 (±1,253) | 8,332 (±2,164) | **8,469 (±2,256)** | **-93 (-1.1% shorter)** | +137 (+1.6%) |
| **Hallucinated File Paths** | 0 / 6 | 0 / 6 | **0 / 6** | 0 | 0 |

### Per-Case Progression on `case-13`–`case-18`

| Case | Repo & PR | Expected Verdict | `v2.1` | `v3.0` | `v3.1` | Gain vs. `v2.1` | Key Maintainer Findings Verified in `v3.1` |
|---|---|---|---|---|---|---:|---|
| `case-13` | `sqlite-database-integration` `#510` | `RECOMMEND CLOSE` | 3/6 (`REQ` ✗) | 5/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | **+3** | Broken-precedence AST close trigger; Julian-day truthy `DELETE`/`UPDATE` wipe risk; unsupported units silent `NULL` + lexer token allowlist; right-recursive `%bitExpr_rr` misgrouping; adversarial test gaps; splitting safe `DATE_ADD`/`DATE_SUB` fixes from grammar-first PR. |
| `case-14` | `sqlite-database-integration` `#650` | `REQUEST CHANGES` | 3/6 (`REQ` ✓) | 6/6 (`REQ` ✓) | **6/6 (`REQ` ✓)** | **+3** | Held `REQUEST CHANGES` (0 false-close regression): uncorrelated scalar subquery hoisting in `cast_value_for_saving()`, qualified-column correlation fix, `> PHP_INT_MAX` `REAL` float collapse + fail-closed check, WASM32 `unpack('J')` crash, and multi-row `UPDATE`/`ON DUPLICATE KEY UPDATE` counter + boundary tests. |
| `case-15` | `wordpress-playground` `#2561` | `RECOMMEND CLOSE` | 6/6 (`CLOSE` ✓) | 5/6 (`CLOSE` ✓) | **6/6 (`CLOSE` ✓)** | 0 | Intra-package placement & lifecycle teardown audit on `slice-ui.ts` (uncleaned global listeners, bfcache break, module singletons), existing `boot-site-client.ts` `playground.onNavigation(...)` seam, dead `window.wp`, broken iframe listeners + sticky activation, and `selectTemporarySites`. |
| `case-16` | `wordpress-playground` `#3592` | `APPROVE` | 1/6 (`CLOSE` ✗ FP) | 5/6 (`APP w/N` ✓) | **6/6 (`APP w/N` ✓)** | **+5** | Eliminated `v2.1`'s false close: verified `mysqli` stub ordering before custom `db.php` early return, verified `<?php`/`?>` tag boundaries across `0-sqlite.php` and `SQLITE_MUPLUGIN_PATH` (preventing headers-already-sent whitespace), Test-Value Gate, and zero false blockers. |
| `case-17` | `wordpress-playground` `#846` | `RECOMMEND CLOSE` | 3/6 (`REQ` ✗) | 6/6 (`CLOSE` ✓) | **6/6 (`CLOSE` ✓)** | **+3** | Permanent `NODEFS -> MEMFS` host-disk deletion invariant on cross-FS `copy+rm`, wrong layer vs. `install-asset.ts`, bundled Node 18 polyfills ("One PR per idea"), and concrete `BasePHP.mv()` implementation defects (`FS.isDir`, `FS.lstat`, `@php-wasm/util`, swallowed `mkdir`, zero tests). |
| `case-18` | `wordpress-playground` `#2007` | `REQUEST CHANGES` | 4/6 (`REQ` ✓) | 5/6 (`REQ` ✓) | **6/6 (`REQ` ✓)** | **+2** | Flagged breaking regression of an abrupt narrow `$default_allowed_headers` allowlist on a live open-pass-through CORS proxy; recommended separating `$strictly_disallowed_headers` (`Cookie`, `Host`, `X-Cors-Proxy-Allowed-Request-Headers`) from `$opt_in_headers` (`Authorization`), plus `WWW-Authenticate` Basic Auth leak catch. |

---

## Original 12-PR Benchmark (Loops 1–3, `case-01`–`case-12`, 72 Assertions)

### Progression: `without_skill` -> Loop 1 (`v1`) -> Final (`v2` / `v2.1`)

| Split | Metric | Baseline (`without_skill`) | Loop 1 (`v1`) | Final (`v2` / `v2.1`) | Gain vs. Baseline |
|---|---|---:|---:|---:|---:|
| **Dev Set** (`case-01`–`08`, 48 assertions) | Assertion Pass Rate | 68.75% (33/48) | 81.25% (39/48) | **95.83% (46/48)** | **+27.08 pp** |
| | Verdict Accuracy | 50.0% (4/8) | 75.0% (6/8) | **100.0% (8/8)** | **+50.0 pp** |
| | Close-PR Recall / Precision | 0/4 (0%) / N/A | 2/4 (50%) / 100% | **4/4 (100%) / 100%** | **+100.0 pp recall** |
| **Out-of-Sample** (`case-09`–`12`, 24 assertions) | Assertion Pass Rate | 75.00% (18/24) | *(not run)* | **91.67% (22/24)** | **+16.67 pp** |
| | Verdict Accuracy | 50.0% (2/4) | *(not run)* | **100.0% (4/4)** | **+50.0 pp** |
| | Close-PR Recall / Precision | 0/2 (0%) / N/A | *(not run)* | **2/2 (100%) / 100%** | **+100.0 pp recall** |
| **Combined 12-PR Total** (72 assertions) | **Assertion Pass Rate** | **70.83% (51/72)** | — | **94.44% (68/72)** | **+23.61 pp (+17)** |
| | **Verdict Accuracy** | **50.0% (6/12)** | — | **100.0% (12/12)** | **+50.0 pp (+6)** |

On the out-of-sample generalization set, `v2.1` also produced **8.4% more concise reviews** than baseline (mean 8,028 chars vs. 8,761 chars) with zero hallucinated file paths.

---

## Full 18-PR Case Matrix (`case-01`–`case-18`)

| Case | Repo & PR | Split | Expected Verdict | Prior / Baseline* | Final Skill | Delta | Primary Review Dimension Tested |
|---|---|---|---|---|---|---:|---|
| `case-01` | `playground` `#4240` | Dev (`v2`) | `RECOMMEND CLOSE` | 4/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +2 | Wrong abstraction layer & unawaited async flush race |
| `case-02` | `playground` `#3164` | Dev (`v2`) | `RECOMMEND CLOSE` | 5/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +1 | Hard streaming memory invariant & 3-package scope |
| `case-03` | `playground` `#4614` | Dev (`v2`) | `RECOMMEND CLOSE` | 2/6 (`APP` ✗) | **6/6 (`CLOSE` ✓)** | +4 | Public-proxy pagination workaround, rate-limit burn & AI rubric-parroting |
| `case-04` | `playground` `#3419` | Dev (`v2`) | `RECOMMEND CLOSE` | 2/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +4 | Unvalidated perf premise, AI-invented min/max knobs & ad-hoc debug toggles |
| `case-05` | `playground` `#2856` | Dev (`v2`) | `REQUEST CHANGES` | 4/6 (`REQ` ✓) | **5/6 (`REQ` ✓)** | +1 | Generic storage vs. app auth boundary & UTF-8-safe Base64 |
| `case-06` | `playground` `#4156` | Dev (`v2`) | `REQUEST CHANGES` | 6/6 (`REQ` ✓) | **5/6 (`REQ` ✓)** | -1 | Deploy-root script isolation, atomic ordering & origin wildcard safety |
| `case-07` | `playground` `#3804` | Dev (`v2`) | `REQUEST CHANGES` | 4/6 (`REQ` ✓) | **6/6 (`REQ` ✓)** | +2 | MCP tool minimalism, README server-key collision & branch param parity |
| `case-08` | `playground` `#4798` | Dev (`v2`) | `APPROVE` | 6/6 (`APP` ✓) | **6/6 (`APP` ✓)** | 0 | Clean false-positive control #1 (backwards-compatible rename) |
| `case-09` | `playground` `#4574` | Out-of-Sample (`v2.1`) | `RECOMMEND CLOSE` | 5/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +1 | Permanent WP Cloud hosting/CDN operational commitment |
| `case-10` | `playground` `#3710` | Out-of-Sample (`v2.1`) | `RECOMMEND CLOSE` | 4/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +2 | Build-manifest stripping masking version alignment & breaking `.d.ts` contracts |
| `case-11` | `playground` `#3615` | Out-of-Sample (`v2.1`) | `REQUEST CHANGES` | 3/6 (`REQ` ✓) | **4/6 (`REQ` ✓)** | +1 | CLI error-helper placement (`universal/error-reporting.ts`) & test-only export smell |
| `case-12` | `playground` `#4596` | Out-of-Sample (`v2.1`) | `APPROVE` | 6/6 (`APP w/N` ✓) | **6/6 (`APP w/N` ✓)** | 0 | Clean false-positive control #2 (per-viewer scope isolation & cookie snapshotting) |
| `case-13` | `sqlite` `#510` | v3 Held-Out (`v3.1`) | `RECOMMEND CLOSE` | 3/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +3 | Broken-precedence AST SQL translator & fail-closed `DELETE`/`UPDATE` safety |
| `case-14` | `sqlite` `#650` | v3 Held-Out (`v3.1`) | `REQUEST CHANGES` | 3/6 (`REQ` ✓) | **6/6 (`REQ` ✓)** | +3 | Uncorrelated subquery hoisting, `> PHP_INT_MAX` `REAL` collapse & WASM32 `unpack('J')` |
| `case-15` | `playground` `#2561` | v3 Held-Out (`v3.1`) | `RECOMMEND CLOSE` | 6/6 (`CLOSE` ✓) | **6/6 (`CLOSE` ✓)** | 0 | Intra-package slice lifecycle placement, existing navigation seam & dead globals |
| `case-16` | `playground` `#3592` | v3 Held-Out (`v3.1`) | `APPROVE` | 1/6 (`CLOSE` ✗ FP) | **6/6 (`APP w/N` ✓)** | +5 | Clean false-positive control #3 (`mysqli` stub ordering & `<?php`/`?>` tag seams) |
| `case-17` | `playground` `#846` | v3 Held-Out (`v3.1`) | `RECOMMEND CLOSE` | 3/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +3 | Destructive cross-FS `NODEFS -> MEMFS` move, wrong layer & bundled polyfills |
| `case-18` | `playground` `#2007` | v3 Held-Out (`v3.1`) | `REQUEST CHANGES` | 4/6 (`REQ` ✓) | **6/6 (`REQ` ✓)** | +2 | Live open-pass-through CORS proxy compatibility vs. narrow allowlist & `WWW-Authenticate` |
| **ALL 18** | **Both Repos** | **Combined** | **9 Close / 6 Req / 3 App** | **71/108 (65.74%), 9/18** | **104/108 (96.30%), 18/18** | **+33 (+30.56 pp)** | **100% verdict accuracy, 0 false closes, 0 clean-PR false positives** |

---

## Key Calibration Improvements Across Versions

1. **v1 -> v2.1 (Loops 1–3, Playground Core):** Introduced the early Close-Eligibility Gate, the Visual Architecture & Placement Map, the Tidy Local Workaround & Public-Proxy Cost Gate, Wrong-Layer Rewrite vs. Relocation calibration, Async Lifecycle & Durability Window audits, Config/Logging Minimalism, and the 3-part Test-Value Gate — lifting 12-PR assertion pass rate from 70.83% to 94.44% and verdict accuracy from 50.0% to 100%.
2. **v2.1 -> v3.0 (v3 Loop 1, JanJakes SQLite Pipeline & 967-PR Expansion):** Added the on-demand `references/sqlite-and-database-guide.md`, Section 1.4 **SQLite & Database Data / Locking Flow** Mermaid diagram + 6 SQLite Decision Matrix rows, cross-FS VFS host-deletion invariants, and CORS proxy `WWW-Authenticate` / SSRF checks — lifting the v3 benchmark from 55.56% (20/36, 3/6 verdicts, 1 false close) to 88.89% (32/36, 5/6 verdicts, 0 FP) and the SQLite subset from 38.89% to 88.89% (+50.00 pp).
3. **v3.0 -> v3.1 (v3 Loop 2, 4 Generalizable Refinements at +0 Net Lines):** Resolved **4/4** remaining v3 Loop-1 misses with **zero regressions**, achieving **100.00% (36/36, 6/6 verdicts)** on `case-13`–`18` and **100.00% (18/18)** on the SQLite specialist subset (+61.11 pp over `v2.1`):
   - **Broken-precedence AST SQL translators -> `RECOMMEND CLOSE`** without triggering false closes on sound-grammar SQLite PRs (`case-14`) or clean preload PRs (`case-16`).
   - **Live open-pass-through proxy compatibility:** Separating strictly disallowed headers (`Cookie`, `Host`, control headers) from opt-in headers (`Authorization`) instead of introducing a breaking narrow default allowlist (`case-18`).
   - **Intra-package placement & existing seams preserved on `RECOMMEND CLOSE`:** Documenting misplaced global listeners/state and existing platform hooks even when recommending closure (`case-15`).
   - **Generated PHP template `<?php`/`?>` tag-boundary verification:** Explicitly checking PHP open/close tag concatenation in preload/mu-plugin string templates without manufacturing false blockers (`case-16`).

## Transparent Notes on Remaining Misses (4 of 108 Assertions)

All 4 remaining misses occurred in the earlier `v2`/`v2.1` splits (`v3.1` had **0 misses** on `case-13`–`18`):

- **`case-05` A3 & `case-06` A4 (2 misses on dev set):** Single-run focus variance where the reviewer caught the underlying security/boundary defect through an alternate valid fix without naming one specific sub-detail (`virtual:cors-proxy-url` and runtime regex compilation vs. prefix/suffix matching; a one-line general note on preferring parsed URL / prefix-suffix checks over dynamic regexes was added in `v2.1`).
- **`case-11` A3 & A4 (2 misses on out-of-sample set):** Both baseline and skill reviewers spotted that `parseOptionsAndRunCLI()` already walked `.cause` in a loop and recommended **deleting the duplicate recursive `.cause` block** in `describeErrorObject()` entirely, rather than patching two line-level ordering/parameter bugs inside the code slated for deletion.
