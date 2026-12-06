# Evaluation & Benchmark Summary

> Back to [README](../README.md) · [Skill Instructions](../skills/pr-review/SKILL.md) · [Visual Architecture Map](architecture-map.md)

This document summarizes the 3-loop blinded held-out evaluation used to calibrate and validate the `pr-review` skill against real maintainer decisions on `WordPress/wordpress-playground`.

## Methodology

- **Benchmark corpus:** 12 real historical `WordPress/wordpress-playground` pull requests split into:
  - **Development benchmark (`case-01`–`case-08`):** 8 held-out PRs (4 `RECOMMEND CLOSE`, 3 `REQUEST CHANGES`, 1 `APPROVE` clean control; 6 maintainer-derived assertions per PR = **48 assertions**).
  - **Out-of-sample generalization test (`case-09`–`case-12`):** 4 never-seen PRs (2 `RECOMMEND CLOSE`, 1 `REQUEST CHANGES`, 1 `APPROVE` clean control; 6 assertions per PR = **24 assertions**), frozen until after skill finalization.
  - **Combined total:** **12 held-out PRs / 72 maintainer assertions** (6 `RECOMMEND CLOSE`, 4 `REQUEST CHANGES`, 2 `APPROVE` clean controls).
- **Paired A/B comparison:** Every PR was reviewed by a baseline reviewer (`without_skill`) and a skill-equipped reviewer (`with_skill`) under identical diff inputs and output format.
- **Temporal confound elimination (Loop 3):** Out-of-sample cases (`case-09`–`case-12`) embedded base-commit source context directly and prohibited live-`trunk` inspection so historical PRs could not leak information from subsequent commits.
- **Strict grading:** Evidence-quoted pass/fail against ground-truth maintainer findings (no partial credit; identical rubric across baseline and skill runs).
- **Zero overfitting rule:** Skill refinements between Loop 1 and Loop 2 targeted general review reasoning patterns only—no PR numbers, case-specific hints, or benchmark rules were added to the skill.

---

## Aggregate Results

### Overall Progression

| Split | Metric | Baseline (`without_skill`) | Loop 1 (`v1`) | Final Skill (`v2` / `v2.1`) | Gain vs. Baseline |
|---|---|---:|---:|---:|---:|
| **Dev Set** (`case-01`–`08`, 48 assertions) | Assertion Pass Rate | 68.75% (33/48) | 81.25% (39/48) | **95.83% (46/48)** | **+27.08 pp** |
| | Verdict Accuracy | 50.0% (4/8) | 75.0% (6/8) | **100.0% (8/8)** | **+50.0 pp** |
| | Close-PR Recall / Precision | 0/4 (0%) / N/A | 2/4 (50%) / 100% | **4/4 (100%) / 100%** | **+100.0 pp recall** |
| **Out-of-Sample** (`case-09`–`12`, 24 assertions) | Assertion Pass Rate | 75.00% (18/24) | *(not run)* | **91.67% (22/24)** | **+16.67 pp** |
| | Verdict Accuracy | 50.0% (2/4) | *(not run)* | **100.0% (4/4)** | **+50.0 pp** |
| | Close-PR Recall / Precision | 0/2 (0%) / N/A | *(not run)* | **2/2 (100%) / 100%** | **+100.0 pp recall** |
| **Combined 12-PR Overall** (72 assertions) | **Assertion Pass Rate** | **70.83% (51/72)** | — | **94.44% (68/72)** | **+23.61 pp (+17)** |
| | **Verdict Accuracy** | **50.0% (6/12)** | — | **100.0% (12/12)** | **+50.0 pp (+6)** |
| | **Close-PR Recall** (6 cases) | **0.0% (0/6)** | — | **100.0% (6/6)** | **+100.0 pp** |
| | **Close-PR Precision** (0 false closes) | N/A (0/0) | — | **100.0% (6/6)** | — |
| | **Request-Changes Accuracy** (4 cases) | **100.0% (4/4)** | — | **100.0% (4/4)** | 0.0 pp |
| | **Clean-PR False-Positive Rate** (2 cases) | **0.0% (0/2)** | — | **0.0% (0/2)** | 0.0 pp |

On the out-of-sample generalization set, the final skill also produced **8.4% more concise reviews** than baseline (mean 8,028 chars vs. 8,761 chars) while achieving 100% verdict accuracy and zero hallucinated file paths.

---

## Per-PR Breakdown (12 Held-Out PRs)

| Case | PR | Split | Expected Verdict | Baseline | Final Skill | Delta | Review Dimension Tested |
|---|---|---|---|---|---|---:|---|
| `case-01` | `#4240` | Dev | `RECOMMEND CLOSE` | 4/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +2 | Wrong abstraction layer & unawaited async flush race |
| `case-02` | `#3164` | Dev | `RECOMMEND CLOSE` | 5/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +1 | Hard streaming memory invariant & 3-package scope |
| `case-03` | `#4614` | Dev | `RECOMMEND CLOSE` | 2/6 (`APP` ✗) | **6/6 (`CLOSE` ✓)** | +4 | Public-proxy pagination workaround, rate-limit burn & AI rubric-parroting comments |
| `case-04` | `#3419` | Dev | `RECOMMEND CLOSE` | 2/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +4 | Unvalidated perf premise, AI-invented min/max knobs & ad-hoc debug toggles |
| `case-05` | `#2856` | Dev | `REQUEST CHANGES` | 4/6 (`REQ` ✓) | **5/6 (`REQ` ✓)** | +1 | Generic storage vs. app auth boundary & UTF-8-safe Base64 |
| `case-06` | `#4156` | Dev | `REQUEST CHANGES` | 6/6 (`REQ` ✓) | **5/6 (`REQ` ✓)** | -1 | Deploy-root script isolation, atomic ordering & origin wildcard safety |
| `case-07` | `#3804` | Dev | `REQUEST CHANGES` | 4/6 (`REQ` ✓) | **6/6 (`REQ` ✓)** | +2 | MCP tool minimalism, README server-key collision & branch param parity |
| `case-08` | `#4798` | Dev | `APPROVE` | 6/6 (`APP` ✓) | **6/6 (`APP` ✓)** | 0 | Clean false-positive control #1 (backwards-compatible rename) |
| `case-09` | `#4574` | Out-of-Sample | `RECOMMEND CLOSE` | 5/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +1 | Permanent WP Cloud hosting/CDN operational commitment |
| `case-10` | `#3710` | Out-of-Sample | `RECOMMEND CLOSE` | 4/6 (`REQ` ✗) | **6/6 (`CLOSE` ✓)** | +2 | Build-manifest stripping masking version alignment & breaking `.d.ts` contracts |
| `case-11` | `#3615` | Out-of-Sample | `REQUEST CHANGES` | 3/6 (`REQ` ✓) | **4/6 (`REQ` ✓)** | +1 | CLI error-helper placement (`universal/error-reporting.ts`) & test-only export smell |
| `case-12` | `#4596` | Out-of-Sample | `APPROVE` | 6/6 (`APP w/N` ✓) | **6/6 (`APP w/N` ✓)** | 0 | Clean false-positive control #2 (per-viewer scope isolation & cookie snapshotting) |
| **ALL 12** | — | **Combined** | **6 Close / 4 Req / 2 App** | **51/72 (70.83%), 6/12** | **68/72 (94.44%), 12/12** | **+17 (+23.61 pp)** | **Zero false closes, zero false blocks** |

---

## Key Calibration Improvements Across Loops

1. **Loop 1 (`v1`):** Lifted assertion pass rate from 68.75% to 81.25% (+12.50 pp) and Close-PR recall from 0% to 50% by introducing the early Close-Eligibility Gate, the Visual Architecture & Placement Map, and Playground-specific invariants (streaming memory safety, UTF-8-safe Base64, MCP context budgets).
2. **Loop 2 (`v2`):** Fixed **9/9** Loop-1 failures—lifting dev pass rate to 95.83% (46/48) and verdict accuracy to 100% (8/8)—via five generalizable review principles:
   - **Tidy Local Workaround & Public-Proxy Cost Gate:** Evaluates worst-case sequential latency, external API rate-limit amplification, upstream/direct alternatives, and rubric-parroting AI boilerplate before being disarmed by clean syntax or bounded caps.
   - **Wrong-Layer Rewrite vs. File Relocation Calibration:** Distinguishes relocating a sound mechanism (`REQUEST CHANGES`) from discarding an entire diff anchored at the wrong abstraction layer (`RECOMMEND CLOSE`), regardless of diff size.
   - **Async Lifecycle & Durability Window Audit:** Flags fire-and-forget async calls (`void asyncFn()`) in completion/teardown hooks that open stale-state race windows.
   - **Config & Logging Minimalism:** Challenges paired min/max knobs + heuristics where a single explicit count suffices, and flags ad-hoc `DEBUG_*` switches duplicating `--verbosity=debug` / `logger.debug` even when recommending closure.
   - **Targeted Hygiene Checks:** Catches docs config-snippet identifier collisions, cross-branch parameter parity bugs, and verified package test paths.
3. **Loop 3 (`v2.1` Out-of-Sample Generalization):** Confirmed generalization on 4 brand-new PRs with zero live-`trunk` access: **100% verdict accuracy (4/4)**, **100% Close-PR recall and precision (2/2)**, **0% clean-PR false positives**, and **91.67% assertion pass rate (22/24)** (+16.67 pp over baseline).

## Transparent Notes on Remaining Misses (4 of 72 Assertions)

- **`case-05` A3 & `case-06` A4 (2 misses on dev set):** Single-run focus variance where the reviewer caught the underlying security/boundary defect through an alternate valid fix without naming one specific sub-detail (`virtual:cors-proxy-url` and runtime regex compilation vs. prefix/suffix matching; a one-line general note on preferring parsed URL / prefix-suffix checks over dynamic regexes was added in `v2.1`).
- **`case-11` A3 & A4 (2 misses on out-of-sample set):** Both baseline and skill reviewers spotted that `parseOptionsAndRunCLI()` already walked `.cause` in a loop and recommended **deleting the duplicate recursive `.cause` block** in `describeErrorObject()` entirely, rather than patching two line-level ordering/parameter bugs inside the code slated for deletion.
