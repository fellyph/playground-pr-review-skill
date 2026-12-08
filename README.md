# WordPress Playground PR Review Skill

Maintainer-calibrated pull request and diff review agent skill—plus a visual architecture and package placement map—for [`WordPress/wordpress-playground`](https://github.com/WordPress/wordpress-playground) and [`WordPress/sqlite-database-integration`](https://github.com/WordPress/sqlite-database-integration).

Synthesized from **967 closed and merged pull requests** (901 in `wordpress-playground` + 66 in `sqlite-database-integration`; 701 merged, 266 closed unmerged, 722 substantive reviews) reviewed by WordPress Playground's **six core maintainers** (**Adam Zieliński**, **Alex Kirk**, **Brandon Payton**, **Bero**, **Yannick Decat**, and **Jan Jakeš** (`JanJakes`, SQLite & database specialist)), and validated through multi-loop blinded held-out benchmarks (`v3.1`).

## Why This Skill Exists

Standard AI code reviews default to line-by-line syntax feedback—often rubber-stamping tidy workarounds that violate core runtime or database invariants, or spending 20 nits on a PR that should be closed or redesigned at a lower layer.

This skill encodes how Playground maintainers actually review PRs:

1. **Problem & premise first ("Why before What")** — validates motivation, upstream-first alternatives, rate-limit/latency costs on public proxies, and single-idea PR focus.
2. **Early Close-Eligibility Gate** — applies a 3-tier rubric *before* style nitpicking so non-viable PRs get a clear, respectful `RECOMMEND CLOSE` with concrete next steps instead of misleading nits.
3. **Architecture & placement verification** — audits every touched file against Playground's 5-layer monorepo, mechanically enforced NX/ESLint scope boundaries, App-vs-Sandbox origin isolation, SQLite & multi-worker locking flows, and required companion artifacts.
4. **Specialist SQLite & database rigor (on demand)** — loads [`references/sqlite-and-database-guide.md`](skills/pr-review/references/sqlite-and-database-guide.md) whenever a PR touches SQL translation, `db.php` preloaders, `wordpress-builds` SQLite bundling, `FileLockManager`, DB tools, OPFS/sync persistence, or `WordPress/sqlite-database-integration` to catch fail-open AST/regex rewrites, uncorrelated subquery hoisting, 64-bit `REAL` collapse, and locking/lifecycle races.
5. **Core systems & clean-code audit** — checks streaming memory safety, destructive cross-FS VFS moves, async durability races, cross-runtime parity (Web/Node, Asyncify/JSPI, Nginx/`php -S`, Windows/macOS/Linux), CORS proxy/security/deployment atomicity, API minimalism, and the 3-part Test-Value Gate.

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

Copy `skills/pr-review/` into your WordPress Playground (or `sqlite-database-integration`) checkout's `.agents/skills/` directory (or your agent's global skills directory):

```bash
git clone https://github.com/fellyph/playground-pr-review-skill.git /tmp/playground-pr-review-skill
mkdir -p /path/to/wordpress-playground/.agents/skills
cp -R /tmp/playground-pr-review-skill/skills/pr-review /path/to/wordpress-playground/.agents/skills/pr-review
chmod +x /path/to/wordpress-playground/.agents/skills/pr-review/scripts/fetch-pr-context.sh
```

> **Prerequisite for GitHub PR fetching:** [`gh` (GitHub CLI)](https://cli.github.com/) authenticated via `gh auth login`. Reviewing local git diffs works offline without `gh`.

---

## Usage Examples

Once installed, prompt your coding agent naturally in a `WordPress/wordpress-playground` or `WordPress/sqlite-database-integration` workspace:

- **Review a Playground PR by number:**
  > Review PR #4156 in WordPress/wordpress-playground
- **Review an upstream SQLite driver PR by URL:**
  > Review https://github.com/WordPress/sqlite-database-integration/pull/650 — check SQL translation semantics, 64-bit bounds, and test coverage.
- **Review a Playground PR by GitHub URL:**
  > Review https://github.com/WordPress/wordpress-playground/pull/3804 — should we merge, request changes, or close it?
- **Review a local branch diff:**
  > Audit my uncommitted changes and branch diff against `trunk` for package placement, boundaries, and test value.
- **Fetch structured PR context directly from the terminal:**
  ```bash
  # By PR number (defaults to WordPress/wordpress-playground)
  ./skills/pr-review/scripts/fetch-pr-context.sh 3504

  # By full GitHub URL (works for both wordpress-playground and sqlite-database-integration)
  ./skills/pr-review/scripts/fetch-pr-context.sh \
    https://github.com/WordPress/sqlite-database-integration/pull/650 \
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
| **`APPROVE`** | Problem, placement, runtime/database invariants, security, clean code, and tests are all sound with no required changes. |
| **`APPROVE WITH NITS`** | Ready to merge as-is; only clearly non-blocking optional polish or follow-up ideas remain. |
| **`REQUEST CHANGES`** | Premise is valid and belongs in this repo, and the core mechanism survives—but concrete blocking issues (relocation/decoupling, security/origin/CORS gaps, sound-AST SQLite execution edge cases, behavioral bugs, API cleanup, or weak tests) must be resolved before merge. |
| **`RECOMMEND CLOSE`** | The PR is ineligible to merge on its current premise (already solved on `trunk`, superseded, better fixed upstream/user-land, fail-open regex or broken-precedence AST SQL translator risking silent corruption, destructive cross-FS host deletion, permanent hosting/ops burden, non-negotiable invariant violation, unvalidated high-cost experiment, bulk AI dump, or entire mechanism anchored at the wrong abstraction layer). Skips style nitpicking while documenting every decisive architectural red flag and a constructive next step. |

---

## Visual Architecture & Placement Map

The skill ships with a complete visual architecture and package ownership reference—including four Mermaid diagrams covering the **5-layer runtime data flow**, **mechanically enforced NX/ESLint dependency boundaries**, **App-vs-Sandbox origin isolation & Personal WP boundaries**, and the **SQLite & Database Data / Locking Flow**, plus a **full Package Ownership Catalog** and a **"Where Does It Belong?" Decision Matrix**.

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

## Benchmark & Evaluation Results (`v3.1`)

Evaluated across **18 held-out real historical PRs (108 maintainer assertions)** across `WordPress/wordpress-playground` and `WordPress/sqlite-database-integration`—8 development cases (`case-01`–`case-08`), 4 out-of-sample generalization cases (`case-09`–`case-12`), and 6 fresh blinded v3 JanJakes/SQLite & 800-PR cases (`case-13`–`case-18`, run with embedded base-commit context and zero live-`trunk` access):

| Metric | Prior / Baseline* | `pr-review` Skill (`v3.1`) | Delta |
|---|---:|---:|---:|
| **Combined Assertion Pass Rate (18 PRs / 108 assertions)** | 65.74% (71/108) | **96.30% (104/108)** | **+30.56 pp (+33)** |
| **Overall Verdict Accuracy (18 PRs)** | 50.0% (9/18) | **100.0% (18/18)** | **+50.0 pp (+9)** |
| **Close-PR Recall** (9 close cases) | 11.1% (1/9) | **100.0% (9/9)** | **+88.9 pp (+8)** |
| **Close-PR Precision** (0 false closes) | 50.0% (1/2; 1 FP) | **100.0% (9/9; 0 FP)** | **+50.0 pp** |
| **Request-Changes Accuracy** (6 cases) | 100.0% (6/6) | **100.0% (6/6)** | 0.0 pp |
| **Clean-PR False-Positive Rate** (3 controls) | 33.3% (1/3 FP) | **0.0% (0/3 FP)** | **-33.3 pp** |
| **v3 SQLite & 800-PR Held-Out Suite** (`case-13`–`18`, 36 assertions) | 55.56% (20/36; 3/6 verdicts) | **100.00% (36/36; 6/6 verdicts)** | **+44.44 pp** |
| **v3 SQLite Specialist Subset** (`case-13`, `14`, `16`, 18 assertions) | 38.89% (7/18; 1/3 verdicts) | **100.00% (18/18; 3/3 verdicts)** | **+61.11 pp** |

*\*Prior / Baseline = `without_skill` on `case-01`–`12` and `v2.1` on `case-13`–`18`.*

Full corpus breakdown, loop-by-loop progression (`Baseline -> v1 -> v2.1 -> v3.0 -> v3.1`), and per-PR matrix: **[`docs/evaluation-summary.md`](docs/evaluation-summary.md)**

---

## Repository Layout

```text
.
├── README.md
├── LICENSE
├── .gitignore
├── docs/
│   ├── architecture-map.md                  # Standalone Visual Architecture & Placement Map (4 diagrams)
│   └── evaluation-summary.md                # 967-PR corpus & 18-PR / 108-assertion benchmark report
└── skills/
    └── pr-review/
        ├── SKILL.md                         # Core 6-step review workflow & output format
        ├── references/
        │   ├── architecture-map.md          # 4 Mermaid diagrams, NX/ESLint boundaries & placement matrix
        │   ├── clean-code-checklist.md      # Repo invariants, TypeScript/POSIX/CORS rules & Test-Value Gate
        │   ├── close-vs-merge-rubric.md     # 3-tier close rubric & borderline calibration guide
        │   ├── reviewer-principles.md       # 6-maintainer systems, streaming, WASM, API & UX principles
        │   └── sqlite-and-database-guide.md # Specialist SQLite, AST translation, db.php & FileLockManager guide
        └── scripts/
            └── fetch-pr-context.sh          # Noise-filtered GitHub PR metadata & diff fetcher
```

## License

[MIT](LICENSE)
