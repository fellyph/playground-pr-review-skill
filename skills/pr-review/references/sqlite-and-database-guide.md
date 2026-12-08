# SQLite & Database Specialist Review Guide

Load this guide during Steps 3 and 4 whenever a PR touches SQLite, MySQL-to-SQLite SQL translation, `db.php` drop-ins or preloaders, `wordpress-builds` SQLite bundling, `FileLockManager`, `@wp-playground/tools` database helpers, `storage`/`sync` database persistence, or `WordPress/sqlite-database-integration`.

This guide reflects the compiler-grade database rigor of Playground's SQLite architecture: **MySQL behavioral fidelity without silent data corruption**, clean separation between upstream driver and Playground runtime wiring, and deterministic multi-worker/browser persistence.

---

## 1. Fail-Closed SQL Translation & Data Integrity

A change that makes previously failing SQL *appear* to succeed while returning wrong rows, coercing wrong types, or mutating the wrong records is **strictly worse than leaving the construct unsupported**.

- **AST / lexer / parser rigor over regex or `str_replace` hacks**: SQL (and `wp-config.php`) rewrites must operate on lexical tokens and grammar ASTs (`WP_SQLite_Driver` / `WPConfigTransformer`), never regex compatibility layers or blind `str_replace` calls that mutate intentional substrings or break on nested expressions and quotes.
- **Fail closed on unsupported syntax and operators (including broken-precedence ASTs)**: Resolve keywords, units, and clauses by token type, translate only verified forms, and reject the rest explicitly. Never silently coerce unsupported syntax to `NULL`, truthy strings, or fallback values — especially in `UPDATE` or `DELETE` predicates where precedence or coercion bugs can wipe an entire table. Even an AST-based visitor warrants `RECOMMEND CLOSE` when its correctness relies on expression grouping the underlying parser grammar does not faithfully enforce, converting fail-closed syntax errors into silent data corruption — fix the grammar or narrow the PR to verified fail-closed forms first (distinct from `REQUEST CHANGES` on a sound-grammar AST PR with a localized execution edge case).
- **Guard SQLite numeric, date, and 64-bit integer edge cases**:
  - Reject unsigned/binary integers above `PHP_INT_MAX` instead of letting SQLite silently collapse distinct 64-bit values into lossy `REAL` floats across SQLite versions.
  - Guard signed 64-bit minimum overflow (`INT64_MIN` / `-9223372036854775808` in `ABS()`), statistical bias in random generators, and SQLite's Julian-day interpretation of bare numbers in date functions.
  - Never mutate process-wide PHP PRNG or global state (`mt_srand()`) when emulating per-connection/per-query MySQL state.
- **Validate UTF-8, escaping, and column defaults strictly**: Reject invalid UTF-8 where MySQL raises an error, quote/hex-encode binary defaults safely (never emit raw unquoted literals), and avoid overbroad default-stripping logic that clobbers valid date defaults or empty-string `''` defaults.
- **Migrate disk schemas alongside `information_schema`**: Repairing `information_schema` metadata alone leaves existing SQLite tables on disk with stale DDL; verify whether a physical table rebuild/migration is required for upgrades.

---

## 2. SQLite vs. MySQL Execution Semantics

Scrutinize every point where SQLite's planner, transaction state machine, or PHP environment diverges from MySQL:

- **Correlated vs. uncorrelated subqueries**: SQLite hoists and evaluates an uncorrelated subquery only **once** per statement. In multi-row `UPDATE` / `ON DUPLICATE KEY UPDATE` assignments using non-deterministic or per-row expressions, ensure the inner query correlates with the qualified target column so it evaluates once per row.
- **Transactions, `SAVEPOINT`, and write locking**:
  - In MySQL autocommit mode, a standalone `SAVEPOINT` is discarded rather than opening a transaction; tracking it as active causes subsequent writes to bypass `BEGIN IMMEDIATE` locking and lets one failed statement roll back unrelated work.
  - Ensure a failed `COMMIT` rolls back cleanly rather than leaving an open transaction, and prefer zero-query empty-statement handling over temp-table hacks.
- **Namespace shadowing, quoting, and duplicate result columns**:
  - Case-insensitive temp-table lookups must not shadow `information_schema` system tables, and `CREATE` / `DROP TEMPORARY TABLE` must behave symmetrically without clobbering same-named base tables.
  - Quote SQLite identifiers consistently (including dotted table names) and preserve positional result columns (SQL result sets legitimately return duplicate column names).
- **`wpdb` fidelity & exact MySQL version gating**:
  - Delegate to `parent::` in `WP_SQLite_DB` (with guarded `try/finally` state toggles) instead of re-implementing `wpdb` methods and silently dropping side effects like `$this->col_meta`.
  - Gate MySQL 8.4 vs. 9.0 behavioral differences explicitly on `mysql_version` (e.g., inline `REFERENCES` enforcement), and match MySQL's exact error ordering and `query()` return values (`true` for DDL vs. `0` for 0-row DML).
- **Zero-`mbstring` portability & hot-path performance**:
  - Core SQLite driver code must run without requiring optional extensions like `mbstring` (or fall back cleanly without relying on `mb_internal_encoding()`), handle multibyte strings and newlines (`/s`) safely, and avoid PCRE backtracking blowups on long `LIKE` patterns.
  - Use ASCII fast paths (`strspn`/`strcspn`, `strcasecmp` over `strtolower` allocations) in hot lexers/scanners only when benchmarked; keep native extensions isolated without renaming PHP source-of-truth files or breaking `git blame`.

---

## 3. Playground ↔ `sqlite-database-integration` Boundary

Keep upstream database translation cleanly separated from Playground's runtime wiring, bundling, locking, and storage layers:

- **Fix SQL/driver/libsqlite bugs upstream**:
  - SQL translation, AST driver, `information_schema`, and MySQL emulation bugs belong in `WordPress/sqlite-database-integration` (refreshed via `bundle-sqlite-database`), never patched via regex/mu-plugin rewrites in `packages/playground/wordpress` (except frozen legacy WP < 6.2 / PHP 5.2 shims).
  - Missing `libsqlite` compile flags (e.g., `SQLITE_ENABLE_COLUMN_METADATA`) or missing `pdo_sqlite` extensions belong in the PHP/WASM build (`packages/php-wasm/compile` or upstream PHP toolchain), never behind partial single-table fallbacks that mask broken joins/subqueries.
  - Keep the generic MySQL-on-SQLite driver free of WordPress-plugin constants (pass them via `$options`), and have Playground consume stable loader entrypoints (`wp-pdo-mysql-on-sqlite.php`) rather than internal driver class paths.
- **Keep `boot.ts` database-engine agnostic & respect custom `db.php`**:
  - Playground CLI supports MySQL as well as SQLite — never assume in shared `wordpress` boot code that every DB failure is a missing SQLite plugin, and keep `SQLite` vs. `MySQL` terminology accurate.
  - Modern PHP loads SQLite via `/internal/shared/preload/0-sqlite.php` (never writing `wp-content/db.php` into user site roots). Define minimal DB compatibility stubs *before* returning early when a custom `wp-content/db.php` exists, and preserve `PLAYGROUND_MANAGED_DB_PHP_MARKER` (`@playground-managed`) on legacy PHP 5.2 drop-ins. When reviewing generated PHP preload or mu-plugin string templates (including on clean approvals), explicitly verify `<?php`/`?>` tag boundaries across every interpolation site — stripping inner PHP open/close tags when concatenating or inlining snippets so stray closing-tag whitespace cannot trigger headers-already-sent errors.
  - Keep `SQLITE_JOURNAL_MODE` defaulting to `'DELETE'` before the first DB connection (WAL sidecars complicate single-file downloads, OPFS flushes, and browser `MEMFS`/`mmap`), while still honoring explicit caller opt-in.
- **Database tools, paths, packaging & permissions**:
  - Read SQLite paths from `/internal/shared/wp-env.php` (`getSqliteDatabasePath()`) instead of hardcoding `.ht.sqlite`; compute sizes inside PHP via `stat()` (`getSqliteDatabaseSize()`) without copying DB bytes to JS; keep phpMyAdmin outside `/wordpress` (`/tools/phpmyadmin`, served via `pathAlias`) so tools work even when WP is broken and never leak into host mounts or exports.
  - Preserve PHP 5.2 syntax in `save-wp-env.php` (`platform-mu-plugins.ts`), never hand-edit `get-sqlite-driver-module-details.ts`, preserve owner-only (`0700`) SQLite directory permissions on Docker exports (`chown -R --reference=/output`), and watch stale CLI cached SQLite ZIPs (`~/.wordpress-playground/`).
- **Multi-worker locking & browser persistence invariants**:
  - In Node multi-worker CLI: keep `fs-ext-extra-prebuilt` in `@php-wasm/node`'s `optionalDependencies` with lazy `loadFsExt()`; enforce outside-in locking (`native -> in-memory`) and inside-out unlocking (`in-memory -> native`) with `finally` rollback in `FileLockManagerComposite`; never call `Atomics.wait()` on the lock-coordinator thread; key fallback locks by `inode:dev:ino` (not path); drop shared locks before retrying blocked exclusive upgrades; and always release locks on `fd_close` and process exit.
  - In Browser/OPFS/Sync: flush migrated DB files to OPFS *before* writing `/wordpress/.playground-site-url`; exclude `.ht.sqlite*` from raw `@php-wasm/fs-journal` replication in `@wp-playground/sync` (replay logical SQL instead); and never use raw FS-journal write activity as a user-edit proxy because SQLite page loads generate heavy background writes to the DB directory.

---

## 4. SQLite & Database Test Rigor

Apply the 3-part Test-Value Gate with extra vigilance for database changes:

- **Prove fail-before-fix (zero tautologies)**: Confirm the assertion actually fails without the PR's fix — e.g., don't test explicit `'0'` defaults on an `INT` column that defaults to `0` implicitly anyway, and don't test transaction rollback using a statement SQLite already auto-rolls back.
- **Exercise real SQLite/MySQL execution semantics**:
  - Multi-row counter tests verifying non-deterministic expressions evaluate once per row (for both `UPDATE` and `ON DUPLICATE KEY UPDATE`).
  - Exact boundary tests for 64-bit integer limits, malformed UTF-8, identifier quoting, transaction/savepoint rollback, and error ordering when multiple columns fail.
  - Isolated per-test tables (no shared legacy fixtures) and explicit `assertQuery()` error checks; for native extensions, verify CI actually runs PHPUnit and WordPress core tests with the extension loaded rather than reflection-only smoke checks.
- **Verify locking & build matrix**:
  - Node locking changes must pass both with native `fs-ext-extra-prebuilt` loaded and with the JS fallback (`file-lock-manager-fallback.spec.ts`, `php-file-locking.spec.ts`).
  - `libsqlite3` / Emscripten C changes must rebuild and test both Asyncify and JSPI (`php-sqlite3.spec.ts`, including Asyncify suspension inside custom PHP SQLite callbacks).

---

## 5. Quick-Reference SQLite & Database Triage Matrix

| Failure Mode / Signal | Typical Severity | Required Action |
|---|---|---|
| Regex / `str_replace` SQL compat layer, or fail-open AST translator built on broken grammar/operator precedence risking silent `UPDATE`/`DELETE` corruption | `RECOMMEND CLOSE` | Reject regex or broken-precedence fail-open rewrite; fix the underlying parser grammar first or narrow to verified fail-closed AST forms. |
| Upstream SQL translation or `libsqlite` bug patched locally in Playground (or partial single-table fallback for missing `SQLITE_ENABLE_COLUMN_METADATA`) | `RECOMMEND CLOSE` | Fix upstream in `WordPress/sqlite-database-integration` or `packages/php-wasm/compile` / PHP toolchain; refresh via `bundle-sqlite-database`. |
| Raw FS-journal write activity used as user-edit proxy, or raw `.ht.sqlite*` byte sync across peers | `RECOMMEND CLOSE` | Reject noisy FS-journal proxy / raw DB sync; use logical SQL replication or explicit domain signals. |
| Sound-grammar AST PR missing localized execution semantics (subquery correlation, `PHP_INT_MAX` fail-closed check, `SAVEPOINT`/failed-`COMMIT` handling, or disk table migration) | `REQUEST CHANGES` | Correlate per-row subquery, reject >`PHP_INT_MAX` cleanly, fix transaction/rollback state, and add non-tautological multi-row/boundary tests. |
| Writing `wp-content/db.php` on modern PHP, breaking custom `db.php` early-return stub ordering, or installing phpMyAdmin inside `/wordpress/` | `REQUEST CHANGES` | Keep preload in `/internal/shared/preload/0-sqlite.php`, define minimal DB stubs before custom `db.php` guard, and serve tools from `/tools/` via `pathAlias`. |
| Hardcoded `.ht.sqlite` path, reading full DB into JS to check size, or `SQLITE_JOURNAL_MODE` set after first DB connection | `REQUEST CHANGES` | Read path via `getSqliteDatabasePath()` (`/internal/shared/wp-env.php`), stat inside PHP via `getSqliteDatabaseSize()`, and keep `'DELETE'` default at boot. |
| `FileLockManager` order reversal, `fs-ext-extra-prebuilt` in required `dependencies`, `Atomics.wait()` on coordinator thread, or path-keyed fallback locks | `REQUEST CHANGES` | Enforce outside-in lock / inside-out unlock with `finally` rollback, keep native addon optional + lazy, wait in requesting worker, key by `inode:dev:ino`, and test fallback. |
| Writing `/wordpress/.playground-site-url` before `flushOpfs()`, relaxing `0700` DB dir permissions, or hand-editing `get-sqlite-driver-module-details.ts` | `REQUEST CHANGES` | Flush OPFS before writing completion marker, keep `chown -R --reference=/output`, and regenerate module details via build scripts. |

