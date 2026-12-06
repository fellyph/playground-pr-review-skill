# WordPress Playground PR Review Skill

Maintainer-calibrated pull request and diff review agent skill—plus a visual architecture and package placement map—for [`WordPress/wordpress-playground`](https://github.com/WordPress/wordpress-playground).

Synthesized from **400+ closed and merged pull requests** reviewed by WordPress Playground core maintainers (**Adam Zielinski**, **Alex Kirk**, **Brandon Payton**, **Bero**, and **Yannick Decat**), and validated through a 3-loop blinded held-out benchmark.

## Why This Skill Exists

Standard AI code reviews default to line-by-line syntax feedback—often rubber-stamping tidy workarounds that violate core runtime invariants or spending 20 nits on a PR that should be closed or redesigned at a lower layer.

This skill encodes how Playground maintainers actually review PRs:

1. **Problem & premise first ("Why before What")** — validates motivation, upstream-first alternatives, rate-limit/latency costs on public proxies, and single-idea PR focus.
2. **Early Close-Eligibility Gate** — applies a 3-tier rubric *before* style nitpicking so non-viable PRs get a clear, respectful `RECOMMEND CLOSE` with concrete next steps instead of misleading nits.
3. **Architecture & placement verification** — audits every touched file against Playground's 5-layer monorepo, mechanically enforced NX/ESLint scope boundaries, App-vs-Sandbox origin isolation, and required companion artifacts.
4. **Core systems & clean-code audit** — checks streaming memory safety, async durability races, cross-runtime parity (Web/Node, Asyncify/JSPI, Nginx/`php -S`, Windows/macOS/Linux), security/deployment atomicity, API minimalism, and the 3-part Test-Value Gate.

---

## Installation

### Via Skills CLI (Recommended)

Install directly using the [Skills CLI](https://github.com/vercel-labs/skills):

```bash
npx skills add fellyph/playground-pr-review-skill
```

To target the `pr-review` skill explicitly:

```bash
npx skills add fellyph/playground-pr-review-skill --skill pr-review
```

### Manual Installation

Copy `skills/pr-review/` into your WordPress Playground checkout's `.agents/skills/` directory (or your agent's global skills directory):

```bash
git clone https://github.com/fellyph/playground-pr-review-skill.git /tmp/playground-pr-review-skill
mkdir -p /path/to/wordpress-playground/.agents/skills
cp -R /tmp/playground-pr-review-skill/skills/pr-review /path/to/wordpress-playground/.agents/skills/pr-review
chmod +x /path/to/wordpress-playground/.agents/skills/pr-review/scripts/fetch-pr-context.sh
```

> **Prerequisite for GitHub PR fetching:** [`gh` (GitHub CLI)](https://cli.github.com/) authenticated via `gh auth login`. Reviewing local git diffs works offline without `gh`.

---

## Usage Examples

Once installed, prompt your coding agent naturally in a `WordPress/wordpress-playground` workspace:

- **Review by PR number:**
  > Review PR #4156 in WordPress/wordpress-playground
- **Review by GitHub URL:**
  > Review https://github.com/WordPress/wordpress-playground/pull/3804 — should we merge, request changes, or close it?
- **Review a local branch diff:**
  > Audit my uncommitted changes and branch diff against `trunk` for package placement, boundaries, and test value.
- **Fetch structured PR context directly from the terminal:**
  ```bash
  # By PR number (defaults to WordPress/wordpress-playground)
  ./skills/pr-review/scripts/fetch-pr-context.sh 3504

  # By full GitHub URL with a larger diff cap
  ./skills/pr-review/scripts/fetch-pr-context.sh \
    https://github.com/WordPress/wordpress-playground/pull/3504 \
    --max-diff-lines 2500

  # Metadata, file list, and discussion only (skip inline diff)
  ./skills/pr-review/scripts/fetch-pr-context.sh 3504 --no-diff
  ```
  `fetch-pr-context.sh` automatically filters noisy lockfiles, `.wasm`/`.zip`/`.dat` binaries, generated handbook snapshots, and `blueprint-schema.json` while reporting every omitted file so nothing slips past unnoticed.

---

## Verdict Taxonomy

Every review leads with one of four calibrated verdicts defined in [`skills/pr-review/references/close-vs-merge-rubric.md`](skills/pr-review/references/close-vs-merge-rubric.md):

| Verdict | When It Applies |
|---|---|
| **`APPROVE`** | Problem, placement, runtime invariants, security, clean code, and tests are all sound with no required changes. |
| **`APPROVE WITH NITS`** | Ready to merge as-is; only clearly non-blocking optional polish or follow-up ideas remain. |
| **`REQUEST CHANGES`** | Premise is valid and belongs in this repo, and the core mechanism survives—but concrete blocking issues (relocation/decoupling, security/origin gaps, behavioral bugs, API cleanup, or weak tests) must be resolved before merge. |
| **`RECOMMEND CLOSE`** | The PR is ineligible to merge on its current premise (already solved on `trunk`, superseded, better fixed upstream/user-land, permanent hosting/ops burden, non-negotiable invariant violation, unvalidated high-cost experiment, bulk AI dump, or entire mechanism anchored at the wrong abstraction layer). Skips style nitpicking while documenting every decisive architectural red flag and a constructive next step. |

---

## Visual Architecture & Placement Map

The skill ships with a complete visual architecture and package ownership reference—including Mermaid diagrams for the **5-layer runtime data flow**, **mechanically enforced NX/ESLint dependency boundaries**, **App-vs-Sandbox origin isolation & Personal WP boundaries**, a **full Package Ownership Catalog**, and a **"Where Does It Belong?" Decision Matrix**.

Read the full standalone document: **[`docs/architecture-map.md`](docs/architecture-map.md)**

```mermaid
flowchart LR
    L1["Layer 1: Foundation\n(@php-wasm/util, logger, scopes,\nstream-compression, cli-util)"]
    L2["Layer 2: PHP-WASM Runtime\n(@php-wasm/universal, web, node,\nfs-journal, web-service-worker)"]
    L3["Layer 3: Playground Core\n(@wp-playground/wordpress, storage,\nblueprints, tools, remote-access, components)"]
    L4["Layer 4: Host / Bridge / SDK\n(@wp-playground/remote, client,\nsync, php-cors-proxy)"]
    L5["Layer 5: Apps & CLIs\n(website, personal-wp, cli,\nmcp, devtools-extension, docs)"]

    L1 --> L2 --> L3 --> L4 --> L5
```

---

## Benchmark & Evaluation Results

Evaluated across **12 held-out historical WordPress Playground PRs (72 maintainer assertions)**—8 development cases (`case-01`–`case-08`) plus 4 fresh out-of-sample generalization cases (`case-09`–`case-12`) run with embedded base-commit source context and zero live-`trunk` access:

| Metric (Combined 12 Held-Out PRs / 72 Assertions) | Baseline (`without_skill`) | `pr-review` Skill (`v2.1`) | Delta |
|---|---:|---:|---:|
| **Maintainer Assertion Pass Rate** | 70.83% (51/72) | **94.44% (68/72)** | **+23.61 pp** |
| **Overall Verdict Accuracy** | 50.0% (6/12) | **100.0% (12/12)** | **+50.0 pp** |
| **Close-PR Recall** (6 close cases) | 0.0% (0/6) | **100.0% (6/6)** | **+100.0 pp** |
| **Close-PR Precision** (0 false closes) | N/A (0/0) | **100.0% (6/6)** | — |
| **Request-Changes Accuracy** (4 cases) | 100.0% (4/4) | **100.0% (4/4)** | 0.0 pp |
| **Clean-PR False-Positive Rate** (2 controls) | 0.0% (0/2) | **0.0% (0/2)** | 0.0 pp |

Full loop-by-loop progression (`Baseline -> Loop 1 -> Loop 2 -> Loop 3 Out-of-Sample`) and per-PR breakdown: **[`docs/evaluation-summary.md`](docs/evaluation-summary.md)**

---

## Repository Layout

```text
.
├── README.md
├── LICENSE
├── .gitignore
├── docs/
│   ├── architecture-map.md              # Standalone Visual Architecture & Placement Map
│   └── evaluation-summary.md            # 3-loop blinded held-out benchmark report
└── skills/
    └── pr-review/
        ├── SKILL.md                     # Core 6-step review workflow & output format
        ├── references/
        │   ├── architecture-map.md      # Diagrams, NX/ESLint boundaries & placement matrix
        │   ├── clean-code-checklist.md  # Repo invariants, TypeScript/POSIX rules & Test-Value Gate
        │   ├── close-vs-merge-rubric.md # 3-tier close rubric & borderline calibration guide
        │   └── reviewer-principles.md   # Maintainer systems, streaming, WASM, API & UX principles
        └── scripts/
            └── fetch-pr-context.sh      # Noise-filtered GitHub PR metadata & diff fetcher
```

## License

[MIT](LICENSE)
