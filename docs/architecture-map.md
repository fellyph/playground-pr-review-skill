# WordPress Playground — Visual Architecture & Placement Map

> **Standalone documentation view** of the bundled skill reference [`skills/pr-review/references/architecture-map.md`](../skills/pr-review/references/architecture-map.md).  
> Used during Step 3 of [`skills/pr-review/SKILL.md`](../skills/pr-review/SKILL.md) alongside the [Close-vs-Merge Rubric](../skills/pr-review/references/close-vs-merge-rubric.md), [SQLite & Database Specialist Guide](../skills/pr-review/references/sqlite-and-database-guide.md), [Reviewer Principles](../skills/pr-review/references/reviewer-principles.md), and [Clean Code Checklist](../skills/pr-review/references/clean-code-checklist.md).  
> Back to [README](../README.md) · [Evaluation Summary](evaluation-summary.md)

Ground-truth reference for verifying package placement, architectural layer boundaries, origin isolation, and required companion updates during WordPress Playground PR reviews.

## Table of Contents
1. [Visual Architecture Diagrams](#1-visual-architecture-diagrams)
   - [1.1 Layered Architecture & Runtime Data Flow](#11-layered-architecture--runtime-data-flow)
   - [1.2 Enforced NX & ESLint Dependency Boundaries](#12-enforced-nx--eslint-dependency-boundaries)
   - [1.3 Origin Isolation, Deployment & Personal WP Boundaries](#13-origin-isolation-deployment--personal-wp-boundaries)
   - [1.4 SQLite & Database Data / Locking Flow](#14-sqlite--database-data--locking-flow)
2. [Package Ownership Catalog](#2-package-ownership-catalog)
   - [2.1 PHP-WASM Layer (`packages/php-wasm/*`)](#21-php-wasm-layer-packagesphp-wasm)
   - [2.2 Playground Layer (`packages/playground/*`)](#22-playground-layer-packagesplayground)
   - [2.3 Supporting, Docs & Repository Infrastructure](#23-supporting-docs--repository-infrastructure)
3. ["Where Does It Belong?" Decision Matrix](#3-where-does-it-belong-decision-matrix)

---

## 1. Visual Architecture Diagrams

### 1.1 Layered Architecture & Runtime Data Flow

WordPress Playground is organized into **five runtime layers** plus **build/meta infrastructure**. Dependencies flow upward from pure runtime-agnostic utilities and compiled PHP WASM binaries, through the universal PHP abstraction and WordPress/Blueprint plumbing, into browser/Node hosts and end-user surfaces.

```mermaid
flowchart TD
    subgraph L0["Layer 0: Build, Compilation & Meta Infrastructure (Private)"]
        COMPILE["php-wasm/compile\n(Docker + Emscripten C/WASM pipeline)"]
        WPB["playground/wordpress-builds\n(WP core ZIPs + SQLite + DOMPurify static scan)"]
        NXEXT["nx-extensions / vite-extensions / bun-extensions\n(Custom NX executors, Vite & Bun plugins)"]
        META["meta\n(eslint-plugin-playground-dev, pr-labels, changelog)"]
    end

    subgraph L1["Layer 1: Foundation Utilities (No PHP Binaries)"]
        UTIL["@php-wasm/util\n(POSIX paths, phpVars, base64, semaphore)"]
        LOGGER["@php-wasm/logger"]
        PROGRESS["@php-wasm/progress"]
        SCOPES["@php-wasm/scopes"]
        STREAM["@php-wasm/stream-compression"]
        CLIUTIL["@php-wasm/cli-util"]
        COMMON["@wp-playground/common\n(LEAN ONLY: cycle-breaking primitives)"]
    end

    subgraph L2["Layer 2: PHP-WASM Runtime Layer"]
        UNIV["@php-wasm/universal\n(UniversalPHP, PHPRequestHandler, PHPProcessManager, FileLockManager)"]
        FSJ["@php-wasm/fs-journal"]
        WSW["@php-wasm/web-service-worker"]
        XDBG["@php-wasm/xdebug-bridge"]
        WEB["@php-wasm/web + web-builds/5-2..8-5\n(Browser WASM Asyncify & JSPI)"]
        NODE["@php-wasm/node + node-builds/5-2..8-5\n(Node.js WASM Asyncify & JSPI)"]
    end

    subgraph L3["Layer 3: WordPress Playground Core & Transport Layer"]
        WP["@wp-playground/wordpress\n(WP boot, wp-config, SQLite preload, mu-plugins)"]
        STORAGE["@wp-playground/storage\n(OPFS / IDB / Node FS / generic Git backends)"]
        BP["@wp-playground/blueprints\n(V1 TS runner, V2 PHP runner, JSON schema)"]
        TOOLS["@wp-playground/tools\n(SQLite helpers, phpMyAdmin)"]
        RACC["@wp-playground/remote-access\n(WebRTC direct tunnel + relay.php)"]
        COMP["@wp-playground/components\n(Reusable React + @wordpress/components UI)"]
    end

    subgraph L4["Layer 4: Host / Bridge / Client SDK Layer"]
        REMOTE["@wp-playground/remote\n(remote.html, service-worker.ts, wordpress-bridge.html)"]
        CLIENT["@wp-playground/client\n(Iframe parent SDK via postMessage/Comlink)"]
        SYNC["@wp-playground/sync\n(Multi-client SQL/FS sync)"]
        CORS["@wp-playground/php-cors-proxy\n(Streaming Git/fetch CORS proxy PHP server)"]
    end

    subgraph L5["Layer 5: Applications, CLIs & Surfaces"]
        WEBAPP["@wp-playground/website\n(playground.wordpress.net SPA + Dock)"]
        EXTRAS["@wp-playground/website-extras\n(Non-PWA pages: php-playground, block-frame)"]
        PWP["@wp-playground/personal-wp\n(my.wordpress.net SharedWorker app)"]
        WPCLI["@wp-playground/cli\n(Local Node server & Blueprint runner)"]
        PHPCLI["@php-wasm/cli + compile-extension\n(Standalone PHP CLI & ext builder)"]
        MCP["@wp-playground/mcp\n(AI MCP server for browser Playground)"]
        DEVTOOLS["@wp-playground/devtools-extension\n(Browser DevTools extension)"]
        DOCS["docs/site\n(Docusaurus + TypeDoc + WP.org handbook manifest)"]
    end

    COMPILE --> WEB
    COMPILE --> NODE
    UTIL --> UNIV
    LOGGER --> UNIV
    PROGRESS --> UNIV
    STREAM --> UNIV
    UNIV --> WEB
    UNIV --> NODE
    UNIV --> FSJ
    UNIV --> WSW
    SCOPES --> WSW
    UNIV --> XDBG

    UNIV --> WP
    COMMON --> WP
    UNIV --> STORAGE
    WP --> BP
    STORAGE --> BP
    COMMON --> BP
    BP --> TOOLS

    WEB --> REMOTE
    WSW --> REMOTE
    BP --> REMOTE
    STORAGE --> REMOTE
    RACC --> REMOTE
    WPB -. "build-time assets only (ESLint exception)" .-> REMOTE

    REMOTE --> CLIENT
    BP --> CLIENT
    CLIENT --> SYNC
    FSJ --> SYNC

    CLIENT --> WEBAPP
    COMP --> WEBAPP
    SYNC --> WEBAPP
    TOOLS --> WEBAPP
    CLIENT --> EXTRAS
    CLIENT --> PWP
    RACC --> PWP
    COMP --> PWP
    NODE --> WPCLI
    BP --> WPCLI
    XDBG --> WPCLI
    CLIUTIL --> WPCLI
    NODE --> PHPCLI
    CLIUTIL --> PHPCLI
    REMOTE --> MCP
    COMP --> DEVTOOLS
    STORAGE --> DEVTOOLS
```

**Core Browser Request & RPC Data Flow:**

```text
Parent App (@wp-playground/website | personal-wp | external embed)
  └─ @wp-playground/client  ──[postMessage / Comlink RPC]──▶  @wp-playground/remote (remote.html)
       ├─ Dedicated Worker (website default) OR SharedWorker (personal-wp explicit opt-in)
       │    └─ @php-wasm/web -> @php-wasm/universal -> PHP WASM (Asyncify or JSPI)
       └─ Hidden wordpress-bridge.html (sandbox origin)
            ◀──[MessagePort / streamed HTTP]──▶ Sandbox /sw.js ◀──▶ Rendered WordPress iframe
```

---

### 1.2 Enforced NX & ESLint Dependency Boundaries

Inter-package dependencies resolve from TypeScript source imports via `tsconfig.base.json` path aliases; the custom `package-json` NX executor generates runtime package dependencies at build time. ESLint enforces five hard dependency rules across `.eslintrc.json` and per-package configs:

```mermaid
flowchart LR
    subgraph RULES["Mechanically Enforced Dependency Constraints"]
        direction TB
        R1["Rule 1: @nx/enforce-module-boundaries\nsourceTag '*' cannot import scope:web-client\n(Overrides: website, website-extras, personal-wp, sync)"]
        R2["Rule 2: @nx/enforce-module-boundaries\nscope:independent-from-php-binaries\ncannot import scope:php-binaries"]
        R3["Rule 3: @nx/enforce-module-boundaries\nscope:cli cannot import scope:browser-only"]
        R4["Rule 4: playground-dev/avoid-wordpress-builds-dependency\nAll TS files except specs & playground/remote\ncannot import @wp-playground/wordpress-builds"]
        R5["Rule 5: @nx/dependency-checks\ncommon, remote-access, tools, wordpress, wordpress-builds\npackage.json must match actual build deps"]
    end

    subgraph T_INDEP["scope:independent-from-php-binaries"]
        UTIL["@php-wasm/util"]
        CLIUTIL["@php-wasm/cli-util"]
        STREAM["@php-wasm/stream-compression"]
    end

    subgraph T_BIN["scope:php-binaries"]
        NODE["@php-wasm/node + node-builds/*"]
        XDBG["@php-wasm/xdebug-bridge"]
        WEB["@php-wasm/web + web-builds/*\n(ALSO scope:browser-only)"]
    end

    subgraph T_BROWSER["scope:browser-only"]
        REMOTE["@wp-playground/remote"]
        WEBB["@php-wasm/web + web-builds/*"]
    end

    subgraph T_CLI["scope:cli (+ scope:php-wasm-public)"]
        WPCLI["@wp-playground/cli"]
        PHPCLI["@php-wasm/cli"]
        COMPEXT["@php-wasm/compile-extension"]
    end

    subgraph T_WEBC["scope:web-client (Leaf apps & client SDK)"]
        CLIENT["@wp-playground/client"]
        SYNC["@wp-playground/sync"]
        WEBSITE["@wp-playground/website"]
        EXTRAS["@wp-playground/website-extras"]
        PWP["@wp-playground/personal-wp"]
    end

    subgraph T_PRIV["Private Unpublished Assets"]
        WPB["@wp-playground/wordpress-builds"]
    end

    T_INDEP -. "FORBIDDEN (R2)" .-> T_BIN
    T_CLI -. "FORBIDDEN (R3)" .-> T_BROWSER
    T_BIN -. "FORBIDDEN (R1)" .-> T_WEBC
    T_CLI -. "FORBIDDEN (R1)" .-> T_WEBC
    T_BROWSER -. "FORBIDDEN (R1)" .-> T_WEBC
    T_CLI -. "FORBIDDEN (R4)" .-> T_PRIV
    T_WEBC -. "FORBIDDEN (R4)" .-> T_PRIV

    T_CLI -- "ALLOWED (Node runtime)" --> NODE
    T_BROWSER -- "ALLOWED (Browser runtime)" --> WEBB
    WEBSITE -- "ALLOWED (pkg override)" --> CLIENT
    WEBSITE -- "ALLOWED (pkg override)" --> SYNC
    PWP -- "ALLOWED (pkg override)" --> CLIENT
    SYNC -- "ALLOWED (pkg override)" --> CLIENT
    REMOTE -- "ALLOWED (pkg override)" --> WPB
```

**Key Separation Rules to Audit in Reviews:**
1. **`universal` vs. `web` vs. `node`**: Runtime-agnostic PHP logic lives in `@php-wasm/universal` (never imports `@php-wasm/web` or `@php-wasm/node`). Browser-only APIs (`Worker`, `ServiceWorker`, OPFS, DOM) belong in `@php-wasm/web`, `@php-wasm/web-service-worker`, or `@wp-playground/remote`. Node-only APIs (`fs`, `worker_threads`, native file locks) belong in `@php-wasm/node` or `@wp-playground/cli`.
2. **`scope:cli` never touches `scope:browser-only`**: `@wp-playground/cli`, `@php-wasm/cli`, and `@php-wasm/compile-extension` must never import `@php-wasm/web`, `@php-wasm/web-*`, or `@wp-playground/remote`.
3. **Binary-free utilities stay binary-free**: `@php-wasm/util`, `@php-wasm/cli-util`, and `@php-wasm/stream-compression` never import `@php-wasm/node`, `@php-wasm/web`, `@php-wasm/xdebug-bridge`, or any `*-builds/*` package.
4. **Never import `@wp-playground/wordpress-builds` in published runtime packages**: It is `private: true` (unpublished). Only `@wp-playground/remote` (build-time assets) and `*.spec.ts` files are exempted.
5. **`@wp-playground/common` is not a general utility bucket**: Only use it when genuinely required to break circular dependencies; otherwise place helpers in their natural owning package.

---

### 1.3 Origin Isolation, Deployment & Personal WP Boundaries

The main website enforces a **two-origin split** (in production WP Cloud, local `npm run dev` on `127.0.0.1:5400` / `4400`, and `build:wordpress-frame` preview on `9500`), while Personal WP (`my.wordpress.net`) keeps its SharedWorker runtime strictly behind an **explicit opt-in**:

```mermaid
flowchart TB
    subgraph APP_ORIGIN["App Origin\nProd: https://playground.wordpress.net\nDev: http://127.0.0.1:5400 | Preview: http://playground.localhost:9500"]
        direction TB
        APP_SW["Root /sw.js (App Role)\n- Caches own release assets only\n- Passes other releases to HTTP (WebKit safety)"]
        SPA["SPA + Dock UI\n- Native OS Directory Picker\n- Save controls verify PHP iframe origin"]
        REMOTE_DOC["remote.html (Same-origin iframe)\n- Inline origin guard (App Origin & root URL)\n- Owns PHP Worker, OPFS & native DirectoryHandles\n- Rejects app-origin scoped HTTP routes"]
        PHP_W["PHP Dedicated Worker (Website default)\n- Runs @php-wasm/web + WordPress\n- Records /wordpress/.playground-site-url"]
        POPUP["wordpress-popup.html (App-origin wrapper)\n- Accepts ONLY scoped WP URLs\n- Exposes NO PHP or FS API\n- Preserves Safari SW partition"]
        SPA --> REMOTE_DOC
        REMOTE_DOC --> PHP_W
        SPA -. "Database tools / top-level scoped GET" .-> POPUP
    end

    subgraph SANDBOX_ORIGIN["WordPress Sandbox Origin\nProd: https://wpsandbox.wordpress.net\nDev: http://127.0.0.1:4400 | Preview: http://wp.playground.localhost:9500"]
        direction TB
        WP_SW["Root /sw.js (Sandbox Role)\n- Chooses role by origin\n- Generates bridge HTML only for own release/buildVersion\n- Never caches platform code in WP CacheStorage"]
        BRIDGE["Hidden wordpress-bridge.html iframe\n- Inline origin guard (Sandbox Origin)\n- Waits for SW activation before PHP startup completes\n- Narrow API: scoped HTTP + static asset dir name only"]
        WP_FRAME["Rendered WordPress iframe\n(/scope:site/...)\n- Cannot read parent DOM/OPFS\n- Cannot invoke parent PHP Client API"]
        WP_FRAME <--> WP_SW
        WP_SW <--> BRIDGE
    end

    subgraph WP_CLOUD["WP Cloud Server / Nginx + custom-redirects-lib.php"]
        NGINX["Nginx (Serves existing files on both hosts)\nDenies hidden paths & .playground-releases/ (403)"]
        ROUTER["custom-redirects.php -> playground_handle_request()\n- App host: rewrites, CORS headers, no-store HTML, private PHP\n- Sandbox host: only bridge aliases + top-level GET redirect to App\n- Iframe/subresource requests never redirect (404)"]
        NGINX --> ROUTER
    end

    subgraph PWP_MODE["Personal WP (my.wordpress.net) — Explicit Opt-In Only"]
        direction TB
        PWP_TABS["Multiple Browser Tabs\n- Explicit SharedWorker opt-in via startPlaygroundWeb\n- Loopback-network delegation owned by personal-wp\n- Own popup HTML entry & no-arg public-file layout"]
        PWP_SW["Personal WP ServiceWorker\n- Sends HTTP directly via MessagePort (no tab broadcast)"]
        PWP_SHARED["SharedWorker PHP Runtime\n- One PHP runtime per site across tabs\n- One-shot personal-wp-version.json check per doc\n- Stale runtime drains requests & flushes OPFS"]
        PWP_TABS --> PWP_SHARED
        PWP_SW <-->|"Direct MessagePort"| PWP_SHARED
    end

    REMOTE_DOC <-->|"Scoped HTTP relay only\n(streamed body ports)"| BRIDGE
    REMOTE_DOC --> WP_FRAME
    POPUP --> WP_FRAME
    SANDBOX_ORIGIN -. "Top-level GET miss -> 302 to App" .-> POPUP
```

**Non-Negotiable Isolation & Policy Invariants:**
- **App vs. Sandbox separation**: PHP, OPFS, and native directory handles always remain on the App Origin. Rendered WordPress runs on the Sandbox Origin (except single-origin standalone/self-hosted builds without a configured sandbox).
- **Bridge privilege cap**: `wordpress-bridge.html` relays HTTP for its assigned scope and reads the public static-asset directory name only. Never expose arbitrary PHP client calls, directory mounting, or runtime selection to the bridge.
- **No hostname or URL-param opt-ins in shared code**: `packages/playground/remote` and public popup documents never opt into SharedWorkers or Personal WP policies by inspecting hostname or query parameters. Keep Personal WP policies strictly inside `packages/playground/personal-wp/`.
- **Inline origin guards**: Every app HTML page (including copied public HTML files) receives an inline origin check — sandbox origin for `wordpress-bridge.html`, app origin + web-root URL for all other pages — verified independently before deployment activation.

---

### 1.4 SQLite & Database Data / Locking Flow

End-to-end boundary across WordPress PHP userland, Playground's preload/packaging layer, upstream `WordPress/sqlite-database-integration`, `libsqlite3` in PHP-WASM, Node multi-worker file locking, and browser OPFS/sync persistence (see [`skills/pr-review/references/sqlite-and-database-guide.md`](../skills/pr-review/references/sqlite-and-database-guide.md) for deep review checks):

```mermaid
flowchart TD
    subgraph WP_APP["WordPress & Admin Tools (PHP Userland)"]
        WPDB["WordPress $wpdb & Plugins\n(MySQL dialect queries)"]
        DBTOOLS["DB Admin Tools\n- @wp-playground/tools: phpMyAdmin DbiMysqli.php\n- website: Adminer MySQL-on-SQLite driver\n- blueprints: runSql / resetData steps"]
        WPENV["/internal/shared/wp-env.php\n(written at shutdown by save-wp-env.php:\ntype, DB_PATH/FQDB, driver_path)"]
        DBTOOLS -. "reads DB path & driver_path" .-> WPENV
    end

    subgraph PRELOAD["Boot & Preload Layer (@wp-playground/wordpress)"]
        BOOT["bootRequestHandler() + bootWordPress()\n- Defines WP_SQLITE_AST_DRIVER=true\n- Defaults SQLITE_JOURNAL_MODE='DELETE'\n- Defines DB_PATH / legacy DB_DIR & DB_FILE\n- Checks assertDatabasePrerequisites()"]
        LAZY["/internal/shared/preload/0-sqlite.php\n(Playground_SQLite_Integration_Loader)\n- Lazy $wpdb proxy: avoids wp-content/db.php\n- Aborts if user-supplied wp-content/db.php exists\n- Legacy PHP 5.2: writes @playground-managed db.php\n  + mysql_* shims + relaxed SQL modes"]
        BOOT --> LAZY
    end

    subgraph UPSTREAM["Upstream SQLite Driver (WordPress/sqlite-database-integration)"]
        BUNDLE["Pre-packaged ZIPs in wordpress-builds\n- trunk (default) | v2.1.16 | v3.0.0-rc.3-php52\n- Extracted to /internal/shared/sqlite-database-integration"]
        AST["WP_SQLite_DB + WP_SQLite_Driver (AST)\n- MySQL-to-SQLite query AST translation\n- information_schema & MySQL function emulation\n- SQL mode & charset/collation handling"]
        BUNDLE --> AST
    end

    subgraph PHP_WASM["PHP-WASM & SQLite C Layer (php-wasm/compile -> web/node-builds)"]
        PDO["PHP ext/pdo_sqlite & ext/sqlite3\n(--with-sqlite3 --enable-pdo --with-pdo-sqlite)"]
        LIBSQLITE["Static libsqlite3.a (SQLite 3.51.0)\n- FTS5, COLUMN_METADATA, USE_URI\n- Asyncify & JSPI variants\n- Asyncify whitelist covers sqlite3OsLock/Step"]
        PDO --> LIBSQLITE
    end

    subgraph VFS_LOCK["Emscripten VFS, Syscall Interception & File Locking"]
        direction LR
        subgraph NODE_PATH["Node.js & Multi-Worker CLI (@php-wasm/node + @wp-playground/cli)"]
            EMLIB["phpwasm-emscripten-library-file-locking-for-node.js\n(intercepts __syscall_fcntl64, js_flock, fd_close)"]
            USERSPACE["wasm-user-space.ts\n(locks NODEFS paths only; MEMFS returns unlocked)"]
            COMP_LOCK["createFileLockManager()"]
            NATIVE["Native Path (default when addon loads)\nFileLockManagerComposite:\n- Outer: FileLockManagerForPosix / ForWindows\n  via optional fs-ext-extra-prebuilt\n- Inner: shared FileLockManagerInMemory\n  (parent CLI thread via comlink-sync)"]
            FALLBACK["JS Fallback (addon missing / ERR_DLOPEN_FAILED)\n- Shared FileLockManagerInMemory keyed by inode:dev:ino\n- Atomics.wait() poll in requesting worker\n- Single-CLI workers only (not cross-OS-process)"]
            NODEFS["Host Disk via NODEFS\n(wp-content/database/.ht.sqlite\nowner-only dir permissions)"]
            EMLIB --> USERSPACE --> COMP_LOCK
            COMP_LOCK --> NATIVE --> NODEFS
            COMP_LOCK --> FALLBACK --> NODEFS
        end

        subgraph BROWSER_PATH["Browser Runtime (@php-wasm/web + @wp-playground/remote)"]
            MEMFS["Emscripten MEMFS\n(single Dedicated Worker or Personal WP SharedWorker)\n- wp-content/database/.ht.sqlite (DELETE journal)"]
            MIGRATE["blueprints-worker.ts: migrateSiteUrl()\n- Checks /wordpress/.playground-site-url\n- Runs replaceSiteUrl() + flushOpfs()\n  BEFORE writing completion marker"]
            FSJ["@php-wasm/fs-journal + @wp-playground/storage\n- Streams VFS mutations to OPFS / IDB\n- Re-attaches journal on PHP runtime rotation"]
            SYNC["@wp-playground/sync (Experimental)\n- Excludes .ht.sqlite* from raw FS journal\n- Replays logical SQL + sharded playground_sequence\n  via AFTER INSERT triggers"]
            MEMFS --> MIGRATE --> FSJ
            MEMFS -. "logical SQL sync" .-> SYNC
        end
    end

    WPDB --> LAZY
    LAZY --> AST
    DBTOOLS --> AST
    AST --> PDO
    LIBSQLITE --> EMLIB
    LIBSQLITE --> MEMFS
```

**Core Locking & Lifecycle Invariants:**
- **Lock outside-in, unlock inside-out (`FileLockManagerComposite`)**: Native OS locks (`fcntl`/`flock`/`LockFileEx`) are acquired *before* the shared in-memory WASM lock manager, rolled back in `finally` on failure, and released *after* the inner lock on unlock/fd-close/process-exit.
- **Never block the lock-coordinator thread**: In the JS fallback, `Atomics.wait()` runs in the requesting worker thread (never the parent thread hosting `FileLockManagerInMemory`), and blocked shared-to-exclusive upgrades drop the handle's own shared lock to avoid reader-upgrade deadlocks.
- **Zero `wp-content/db.php` pollution on modern PHP**: SQLite loads via `/internal/shared/preload/0-sqlite.php`, respecting user-supplied `wp-content/db.php`. Only legacy PHP 5.2 writes a `wp-content/db.php`, tagged with `PLAYGROUND_MANAGED_DB_PHP_MARKER` (`@playground-managed`).
- **Atomic URL migration persistence**: `blueprints-worker.ts` flushes migrated DB/files to OPFS *before* writing `/wordpress/.playground-site-url`, allowing safe retry on interrupted flushes.

---

## 2. Package Ownership Catalog

### 2.1 PHP-WASM Layer (`packages/php-wasm/*`)

| Directory | Package (`NX Name`) | Publish | NX Tags | What Belongs Here | What Does NOT Belong Here |
|---|---|---|---|---|---|
| `packages/php-wasm/util` | `@php-wasm/util` (`php-wasm-util`) | Public lib | `scope:independent-from-php-binaries` | Runtime-agnostic helpers: POSIX paths (`src/lib/paths.ts`: `joinPaths`, `dirname`, `basename`, `normalizePath`, `ensureAbsolutePath`, `resolvePathUnder`), UTF-8-safe Base64 (`encodeStringAsBase64`, `decodeBase64ToString`, `base64ToUint8Array`), `phpVars`, `semaphore`, `sprintf`, `createSpawnHandler`, `splitShellCommand`, error types. | PHP binaries, Node `fs`/`path`, browser DOM, or WordPress concepts. |
| `packages/php-wasm/logger` | `@php-wasm/logger` (`php-wasm-logger`) | Public lib | *(none)* | Structured logging primitives and log collectors shared across PHP-WASM and Playground. | UI log viewers, binary runtimes, WordPress logic. |
| `packages/php-wasm/progress` | `@php-wasm/progress` (`php-wasm-progress`) | Public lib | *(none)* | `ProgressTracker` and download/execution progress event aggregation. | React UI spinners (`PaneLoading`/`InlineProgress` live in `website`). |
| `packages/php-wasm/scopes` | `@php-wasm/scopes` (`php-wasm-scopes`) | Public lib | *(none)* | Scoped URL parsing/formatting (`/scope:<id>/...`) used by service workers, remote, and remote-access. | HTTP routing, ServiceWorker registration, WordPress logic. |
| `packages/php-wasm/stream-compression` | `@php-wasm/stream-compression` (`php-wasm-stream-compression`) | Public lib | `scope:independent-from-php-binaries` | Stream-based ZIP/GZIP/compression readers and writers. | PHP `ZipArchive` wrappers (`@wp-playground/common`), PHP binaries. |
| `packages/php-wasm/cli-util` | `@php-wasm/cli-util` (`php-wasm-cli-util`) | Public lib | `scope:independent-from-php-binaries` | Shared CLI helpers: terminal formatting, mount path parsing, Xdebug path mappings. | PHP binary loading, WordPress CLI commands, Blueprint execution. |
| `packages/php-wasm/universal` | `@php-wasm/universal` (`php-wasm-universal`) | Public lib | *(none)* | Platform-agnostic PHP abstraction: `UniversalPHP`, `PHP`, `PHPRequestHandler`, `PHPProcessManager`, `PHPWorker`, `FileLockManager`, `HTTPCookieStore`, `error-reporting.ts`, `loadExtension`, `supported-php-versions.ts`, Emscripten TS bindings, Asyncify crash diagnostics. | Browser-only (`@php-wasm/web`), Node-only (`@php-wasm/node`), WASM binaries, heavy downstream parsers, WordPress code. |
| `packages/php-wasm/fs-journal` | `@php-wasm/fs-journal` (`php-wasm-fs-journal`) | Public lib | *(none)* | Filesystem change journaling bindings for sync and change tracking. | Sync transport/UI (`@wp-playground/sync`). |
| `packages/php-wasm/web-service-worker` | `@php-wasm/web-service-worker` (`php-wasm-web-service-worker`) | Public lib | *(none)* | Reusable ServiceWorker request-interception and messaging utilities for PHP.wasm in browsers. | Playground release routing or WP static-asset caching (`@wp-playground/remote/service-worker.ts`). |
| `packages/php-wasm/web` | `@php-wasm/web` (`php-wasm-web`) | Public lib | `scope:php-binaries`, `scope:browser-only` | Browser PHP.wasm runtime loader, Web Worker / SharedWorker adapters, browser FS mounts, Asyncify/JSPI feature detection. | Node.js APIs, WordPress boot logic, React UI. |
| `packages/php-wasm/web-builds/{5-2,7-4,8-0..8-5}` | `@php-wasm/web-<ver>` | Public libs | `scope:php-binaries`, `scope:browser-only` | Pre-compiled browser PHP WASM + JS loader binaries (Asyncify & JSPI + dynamic side modules) generated by `php-wasm/compile`. | Hand-edited business logic or runtime abstractions. |
| `packages/php-wasm/node` | `@php-wasm/node` (`php-wasm-node`) | Public lib | `scope:php-binaries` | Node.js PHP.wasm runtime loader, `NODEFS` mounting, native/fallback file locks (`fs-ext-extra-prebuilt` stays in `optionalDependencies`), native sockets. | Browser APIs, WordPress boot/Blueprint logic, CLI argument parsing. |
| `packages/php-wasm/node-builds/{5-2,7-4,8-0..8-5}` | `@php-wasm/node-<ver>` | Public libs | `scope:php-binaries` | Pre-compiled Node.js PHP WASM + JS loader binaries generated by `php-wasm/compile`. | Hand-edited business logic. |
| `packages/php-wasm/xdebug-bridge` | `@php-wasm/xdebug-bridge` (`php-wasm-xdebug-bridge`) | Public lib | `scope:php-binaries` | DBGp Xdebug bridge server connecting IDEs to PHP.wasm. | WordPress CLI flags or browser DevTools UI. |
| `packages/php-wasm/cli` | `@php-wasm/cli` (`php-wasm-cli`) | Public CLI | `scope:php-wasm-public`, `scope:cli` | Standalone Node.js `php-wasm` CLI binary. | WordPress-specific features (`@wp-playground/cli`), browser-only imports. |
| `packages/php-wasm/compile-extension` | `@php-wasm/compile-extension` (`php-wasm-compile-extension`) | Public CLI | `scope:php-wasm-public`, `scope:cli` | CLI & tooling to compile external PHP extensions as WASM `SIDE_MODULE`s across PHP versions. | Core PHP main-module Dockerfiles (`php-wasm/compile`), browser-only imports. |
| `packages/php-wasm/compile` | `@php-wasm/compile` (plus `shared/*`) | Private | *(none)* | Docker + Emscripten + Makefile C/WASM compilation pipeline, pinned `base-image/Dockerfile`, `php/Dockerfile`, custom WASM C extensions, shared side-module build scripts. | Runtime TypeScript libraries. |

### 2.2 Playground Layer (`packages/playground/*`)

| Directory | Package (`NX Name`) | Publish | NX Tags | What Belongs Here | What Does NOT Belong Here |
|---|---|---|---|---|---|
| `packages/playground/common` | `@wp-playground/common` (`playground-common`) | Public lib | *(none)* | **Ultra-lean only:** cycle-breaking shared primitives (`RecommendedPHPVersion`, `createMemoizedFetch`, `unzipFile`, `zipDirectory`). | General utilities or new features — put them in their owning package. |
| `packages/playground/wordpress` | `@wp-playground/wordpress` (`playground-wordpress`) | Public lib | *(none)* | WordPress runtime plumbing: `boot.ts`, `wp-config.ts`, `wp-config-transformer.php`, SQLite preload, platform mu-plugins (`/internal/shared/mu-plugins`), rewrite rules, version detection, legacy WP adapters, streaming tar extraction. | Pre-packaged WP core binary ZIPs (`wordpress-builds`), Blueprint steps (`blueprints`), browser iframe/SW orchestration (`remote`). |
| `packages/playground/wordpress-builds` | `@wp-playground/wordpress-builds` | **Private** | *(none)* | WordPress version compilation pipeline, SQLite builds, `validate-static-documents` DOMPurify scanner & `static-document-exceptions.json`. | Direct runtime imports from any published package (blocked by ESLint). |
| `packages/playground/storage` | `@wp-playground/storage` (`playground-storage`) | Public lib | *(none)* | Generic filesystem persistence backends (OPFS, IndexedDB, Node FS, generic Git sparse-checkout/sync) and storage-specific `src/lib/paths.ts`. | App-specific OAuth tokens, hardcoded proxy URLs, website UI save/export modals (`website`), general POSIX path utils (`@php-wasm/util`). |
| `packages/playground/blueprints` | `@wp-playground/blueprints` (`playground-blueprints`) | Public lib | *(none)* | Declarative Blueprint system: steps (`src/lib/steps/`), V1 TS runner (`v1/`), V2 PHP runner (`v2/`), resource loaders, schema generator (`public/blueprint-schema.json`). | Website Blueprint editor UI (`website`), CLI flag parsing (`cli`), WordPress binary bundling (`wordpress-builds`). |
| `packages/playground/tools` | `@wp-playground/tools` (`playground-tools`) | Public lib | *(none)* | WordPress developer inspection/DB tools (SQLite path/size helpers, phpMyAdmin integration). | Website Dock layout/chrome (`website`), general PHP utilities (`@php-wasm/util`). |
| `packages/playground/remote-access` | `@wp-playground/remote-access` | Private lib | *(none)* | Shared Remote Access transport: WebRTC `RTCDataChannel` tunnel, `relay.php` signaling, connect codes, host/viewer SW relays. | App-specific UI or Personal WP lifecycle/UX policies (`personal-wp`). |
| `packages/playground/remote` | `@wp-playground/remote` (`playground-remote`) | Public lib | `scope:browser-only` | Browser Playground iframe host: `remote.html`, `service-worker.ts`, `wordpress-bridge.html`, `wordpress-popup.ts`, `release-id.ts`, `wordpress-static-assets.ts`, WebMCP frame bridge, worker boot & `/wordpress/.playground-site-url` migration. | Personal WP hostname/URL-param opt-ins, Website Dock/Redux UI, Node/CLI code. |
| `packages/playground/client` | `@wp-playground/client` (`playground-client`) | Public lib | `scope:web-client` | Public JavaScript SDK (`startPlaygroundWeb`, Comlink wrapper, bundled types) for embedding Playground in iframes. | Global mutable allowlists, internal app UI, imports by non-client libraries. |
| `packages/playground/components` | `@wp-playground/components` (`playground-components`) | Public lib | *(none)* | Reusable, app-agnostic React UI built on `@wordpress/components` shared across website, personal-wp, devtools, and blocks. | Website Redux store or website-specific Dock/site-manager panels. |
| `packages/playground/sync` | `@wp-playground/sync` | Private lib | `scope:web-client` | Experimental multi-client SQL + filesystem sync across Playground instances. | Core storage backends (`storage`), non-web-client library dependencies. |
| `packages/playground/website` | `@wp-playground/website` | Private app | `scope:web-client` | Main `playground.wordpress.net` SPA: Dock (`src/components/dock/tool-registry.tsx`), Site Manager, Blueprint editor, `PaneLoading`/`InlineProgress`, Reprint import (`src/lib/reprint/`), GitHub OAuth & PR preview, Playwright E2E, `bin/assemble-website.mjs`, `bin/wordpress-frame/`. | Reusable cross-app primitives (`components`/`tools`), WP Cloud server scripts (`website-deployment`), non-offline extra pages (`website-extras`), Personal WP features. |
| `packages/playground/website-extras` | `@wp-playground/website-extras` | Private app | `scope:web-client` | Extra pages on `playground.wordpress.net` excluded from offline PWA prefetch (`beta-php-playground.html`, `playground-block-frame.html`). | Core offline SPA features. |
| `packages/playground/website-deployment` | *(no npm pkg)* | Private infra | *(none)* | Production WP Cloud two-host deployment & routing: single `apply-update.sh` + `apply-update.php`, `custom-redirects.php` + `custom-redirects-lib.php` (`playground_handle_request()`), `deploy-website.sh`, `test-staging-deployment.sh`, `check-deployment.sh`, `wordpress-frame/compatibility.md`, `my-wordpress-net/`. | Second installer scripts or second PHP routers, frontend app code. |
| `packages/playground/personal-wp` | `@wp-playground/personal-wp` | Private app | `scope:web-client` | End-user `my.wordpress.net` app: persistent OPFS site, welcome/backups/health check, **explicit SharedWorker opt-in**, loopback-network delegation, own `wordpress-popup.html`, one-shot `personal-wp-version.json` check. | Shared WebRTC transport (`remote-access`), shared remote/bridge core (`remote`). |
| `packages/playground/cli` | `@wp-playground/cli` (`playground-cli`) | Public CLI | `scope:php-wasm-public`, `scope:cli` | Local Node.js Playground CLI (`cli.ts` owns `process.exit()` & signals; `run-cli.ts` is the reusable programmatic API), `--auto-mount`, `--mount`, multi-worker pool, V1/V2 blueprint CLI runners. | Browser-only imports (`scope:browser-only`), React UI, `process.exit()` inside `run-cli.ts`. |
| `packages/playground/mcp` | `@wp-playground/mcp` (`playground-mcp`) | Public lib | *(none)* | MCP server & client connecting AI agents to browser Playground (keep tool count minimal for LLM context budgets). | Website UI panels or CLI server logic. |
| `packages/playground/devtools-extension` | `@wp-playground/devtools-extension` | Private app | *(none)* | Browser DevTools extension for inspecting Playground instances. | Core website/remote runtime logic. |
| `packages/playground/php-cors-proxy` | `@wp-playground/php-cors-proxy` | Private PHP | *(none)* | Runtime streaming PHP CORS proxy served over HTTP (rate-limiting, origin validation, streaming curl relay). | Build/deploy scripts (those live in `php-cors-proxy-deployment/` so they are never HTTP-addressable). |
| `packages/playground/php-cors-proxy-deployment` | *(no npm pkg)* | Private infra | *(none)* | Deployment scripts, config generators, rate-limiting SQL setup, and origin lists for `php-cors-proxy`. | Runtime HTTP proxy entrypoints (`php-cors-proxy/`). |
| `packages/playground/test-built-npm-packages` | *(2 integration suites)* | Private tests | *(none)* | External CJS/Jest and ESM/Vitest consumer tests against published npm tarballs via local registry. | Unit tests (co-locate as `*.spec.ts` next to implementation). |

### 2.3 Supporting, Docs & Repository Infrastructure

| Directory | Package / Role | What Belongs Here | What Does NOT Belong Here |
|---|---|---|---|
| `packages/docs/site` | `docs-site` (Docusaurus) | Public docs (`docs/`), localized docs (`i18n/{hi,bn,pt-BR}/`), TypeDoc API reference, WP.org handbook manifest, generated `static/handbook/`, doc screenshots (`static/img/`). | Runtime library code; relative `/img/...` Markdown links (WP.org importer requires raw GitHub trunk URLs). |
| `packages/nx-extensions` | `@wp-playground/nx-extensions` | Custom NX executors (`build`, `built-script`, `package-json`, `assert-built-esm-and-cjs`, `package-for-self-hosting`) and generators. | Runtime app/PHP logic. |
| `packages/vite-extensions` | Shared Vite plugins | Reusable Vite plugins (`vite-static-release.ts`, `vite-wasm-loader.ts`, `vite-ts-config-paths.ts`, `vite-build-version.ts`, offline asset list). | Duplicated one-off Vite plugins inside individual app configs. |
| `packages/bun-extensions` | Shared Bun plugins | Bun loader plugins (`import-files-as-text.ts`) used by scripts/tests. | Runtime library exports. |
| `packages/meta` | Repo lint / label / changelog tooling | Custom ESLint rules (`avoid-wordpress-builds-dependency`), PR auto-label rules (`label-rules.mjs`), changelog generator (`changelog.ts`). **Not an NX project** — run dedicated test commands! | Published runtime code. |
| `.github/` & `tools/` | CI workflows, templates, check scripts | `ci.yml`, deploy workflows, `PULL_REQUEST_TEMPLATE.md`, `check-node-engine-alignment.sh`, publish scripts. | Application source code. |

---

## 3. "Where Does It Belong?" Decision Matrix

Use this matrix during Step 3 to verify file placement, catch subtle boundary leaks, and confirm companion updates.

| Change Type | Exact Target Location | Required Companion Updates / Checks | Common Misplacement Red Flags |
|---|---|---|---|
| **New or updated Blueprint step** | `packages/playground/blueprints/src/lib/steps/<step>.ts` + `<step>.spec.ts` + register in `handlers.ts` & `index.ts` | Run `npx nx build playground-blueprints` to regenerate `public/blueprint-schema.json` (not auto-rebuilt in `npm run dev`). Add JSDoc example for auto-docs. | Putting step logic in `website` or `cli`; forgetting to rebuild `blueprint-schema.json`; duplicating an existing step. |
| **POSIX path manipulation** | Reuse `@php-wasm/util` (`src/lib/paths.ts`); storage-specific helpers go in `packages/playground/storage/src/lib/paths.ts` | Add co-located unit tests next to `paths.ts`. | Importing `node:path` for VFS paths; inventing ad-hoc regex/split normalization or backslash rewriting inside feature files. |
| **PHP runtime & shared error/event utilities** | Shared -> `@php-wasm/universal/src/lib/` (fold into existing modules like `error-reporting.ts` rather than parallel files); Browser -> `@php-wasm/web`; Node -> `@php-wasm/node` | Run `npx nx affected --target=lint` and test both Asyncify & JSPI. Keep lower-level packages emitting raw bytes (`Uint8Array`) instead of pulling in heavy parsers. | Exporting internal helpers from CLI entrypoints solely for tests; creating parallel helper files; importing `web`/`remote` in `universal` or `cli`; putting `fs-ext-extra-prebuilt` in `dependencies` instead of `optionalDependencies`. |
| **Generic storage/Git vs. app auth/proxy** | Generic Git/FS operations -> `packages/playground/storage/` (inject headers/callbacks, throw typed auth errors); GitHub OAuth & proxy URLs -> `packages/playground/website/` | Inject app-specific headers/config via options/callbacks rather than hardcoding URLs or host checks in `storage`. | Checking for GitHub hostnames, reading GitHub tokens, or hardcoding CORS proxy URLs inside `@wp-playground/storage`. |
| **CLI binary vs. programmatic library** | `process.exit()` & signal handlers -> `packages/playground/cli/src/cli.ts`; reusable programmatic runner -> `packages/playground/cli/src/run-cli.ts`; shared CLI formatting/mounts -> `@php-wasm/cli-util` | Preserve clean user-facing CLI errors (avoid dumping raw stack traces on expected errors like `EADDRINUSE`) while returning structured results or throwing cleanly in `run-cli.ts`. | Calling `process.exit()` from `run-cli.ts`; importing `scope:browser-only` packages in CLI. |
| **Platform mu-plugins vs. user site files** | Playground-owned runtime mu-plugins -> `/internal/shared/mu-plugins` (via `@wp-playground/wordpress`) | Preserve `/internal/shared` structure for downstream consumers (Studio, Telex, wp-env). | Writing Playground-owned mu-plugins into `/wordpress/wp-content/` where they pollute user site exports. |
| **New Website Dock tool / panel** | Register in `packages/playground/website/src/components/dock/tool-registry.tsx`; developer tools use `group: 'developer'` + `SiteToolPanelProps` with adapter in `site-tool-renderers.tsx` | Reuse shared UI primitives/tokens and verify visually alongside neighboring screens. | Creating a parallel navigation list, secondary routing table, or bespoke CSS wrapper. |
| **Website loading / progress UI** | `packages/playground/website/src/components/pane-loading/index.tsx`: `PaneLoading` (whole Dock pane unavailable) or `InlineProgress` (surrounding pane visible) | Keep spinner inside action button only when the button is the sole progress surface. | Rendering two spinners for one operation, or inventing a new loading container. |
| **Shared React UI vs. Website-only UI** | Shared across apps/DevTools/blocks -> `packages/playground/components/src/` (built on `@wordpress/components`); Website Redux/Dock UI -> `packages/playground/website/src/components/` | Avoid unnecessary wrappers around `@wordpress/components` primitives. | Coupling `playground/components` to `website` Redux state or `scope:web-client` packages; copying files between `website` and `personal-wp` instead of exporting. |
| **Personal WP (`my.wordpress.net`) policy** | `packages/playground/personal-wp/` (SharedWorker opt-in, loopback delegation, custom popup, version check, welcome/backups) | Keep SharedWorker behind explicit `startPlaygroundWeb` opt-in; keep WebRTC transport in `@wp-playground/remote-access`. | Inspecting `location.hostname` or URL params inside `packages/playground/remote` or public popup HTML to enable Personal WP behavior. |
| **WP Cloud / CORS Proxy deployment scripts** | Website routing -> `website-deployment/custom-redirects-lib.php` (`playground_handle_request()`); Installer -> `apply-update.sh` + `apply-update.php`; Upload assembly -> `website/bin/assemble-website.mjs`; CORS proxy deploy/generators -> `php-cors-proxy-deployment/` | Run `test:wordpress-frame-router` & `test:static-file-ranges`; update `website-deployment/wordpress-frame/compatibility.md` when touching marked compatibility code; keep deployments atomic. | Putting build/deploy/generator PHP scripts inside HTTP-served runtime directories (`php-cors-proxy/` or web root); adding a second installer/router; exposing `.playground-releases/`; dropping inline origin guards. |
| **WordPress builds & static validation** | `packages/playground/wordpress-builds/` (`build/static-document-exceptions.json` for reviewed upstream defects) | Run `playground-wordpress-builds:validate-static-documents`; never auto-approve hashes or rewrite upstream bytes. | Importing `@wp-playground/wordpress-builds` in published packages; bypassing DOMPurify validation. |
| **PHP C extensions & WASM builds** | `packages/php-wasm/compile/` (shared side-module helpers in `compile/shared/`) -> outputs in `{web,node}-builds/<ver>/{asyncify,jspi}/` | Rebuild affected WASM binaries when C/Emscripten sources change; test both Asyncify & JSPI and PHP 8.4/8.5 version guards; prefer dynamic `SIDE_MODULE` / external custom extensions for niche extensions. | Casually changing pinned Emscripten in `base-image/Dockerfile`; duplicating Dockerfile pipelines instead of sharing in `compile/shared/`; bloating default web WASM binaries statically. |
| **Monorepo npm dependencies & Vite plugins** | New npm dependencies -> root `package.json`; shared Vite plugins -> `packages/vite-extensions/` | Keep `fs-ext-extra-prebuilt` in `@php-wasm/node`'s `optionalDependencies`; keep `packages/playground/website/src/lib/reprint/release.json` updated via `update-reprint` target. | Adding workspace npm dependencies directly to leaf `package.json` files (unless required by `@nx/dependency-checks` / `optionalDependencies`); hand-editing gitignored Reprint assets. |
| **Docs, JSDoc & handbook snapshots** | `packages/docs/site/docs/`, `i18n/<locale>/`, `static/img/` | Regenerate & commit `packages/docs/site/static/handbook/`; use raw GitHub trunk URLs for images; run `check-orphan-pages` and `test-plugins`. | Relative `/img/...` links in Markdown (broken by WP.org importer); stale `static/handbook/`; unverified or deprecated API code snippets. |
| **Meta tooling (ESLint, PR labels, changelog)** | `packages/meta/src/{eslint-plugin-playground-dev,pr-labels,changelog.ts}` | Run `node --test packages/meta/src/pr-labels/*.test.mjs` and `bun test packages/meta/src/changelog.spec.ts`. | Assuming `nx affected --target=test` covers `packages/meta`; placing shorter path prefixes before longer ones in `PACKAGE_RULES`. |
| **MySQL-to-SQLite SQL translation / driver bug** | **Upstream** `WordPress/sqlite-database-integration` -> then refresh ZIP via `packages/playground/wordpress-builds/build/refresh-sqlite-integration-plugin.js` (`bundle-sqlite-database`) | Re-run `scripts/patch-sqlite-for-php52.mjs` if updating the PHP 5.2 pin; never hand-edit `get-sqlite-driver-module-details.ts`; run `validate-static-documents`. | Patching SQL translation or AST driver queries via ad-hoc string/regex rewrites inside `packages/playground/wordpress` or mu-plugins. |
| **SQLite boot preload, constants & DB prerequisites** | `packages/playground/wordpress/src/` (`boot.ts`, `index.ts`, SQLite preload loader, `database-prerequisites.ts`, `platform-mu-plugins.ts`); legacy PHP 5.2 shims in `src/legacy-wp/` | Keep `WP_SQLITE_AST_DRIVER=true` and `SQLITE_JOURNAL_MODE='DELETE'` default before first connection; keep `boot.ts` DB-engine agnostic (CLI also runs MySQL); preserve user `wp-content/db.php` guard and PHP 5.2 syntax in `save-wp-env.php`; run `database.spec.ts`. | Writing `wp-content/db.php` on modern PHP; putting SQLite plugin files in `/wordpress/wp-content/` instead of `/internal/shared/`; dropping `@playground-managed` marker on legacy `db.php`. |
| **SQLite inspection helpers & phpMyAdmin/Adminer** | Shared DB helpers & phpMyAdmin contract -> `packages/playground/tools/src/` (`get-sqlite-database-path.ts`, `get-sqlite-database-size.ts`, `phpmyadmin/`); Website Database Panel & Adminer UI -> `packages/playground/website/src/components/site-manager/site-database-panel/` | Read DB path/driver from `/internal/shared/wp-env.php`; stat sizes inside PHP without copying DB bytes to JS; keep `/tools/phpmyadmin` outside `/wordpress` (served via `pathAlias`). | Hardcoding `/wordpress/wp-content/database/.ht.sqlite` in UI/tools; reading the full SQLite file into JS just to check size; installing phpMyAdmin inside `/wordpress` where it pollutes host mounts/exports. |
| **SQLite C/WASM compilation (`libsqlite3`)** | `packages/php-wasm/compile/libsqlite3/Dockerfile` + `packages/php-wasm/compile/php/Dockerfile` + `phpwasm-emscripten-library-file-locking-for-node.js` | Rebuild both Asyncify and JSPI binaries; keep Asyncify whitelist updated for `sqlite3OsLock`/`Step`/PDO hooks; run `php-sqlite3.spec.ts` (including async PHP callbacks). | Upgrading SQLite or flags in Dockerfile without rebuilding both Asyncify & JSPI outputs or testing custom async SQLite functions. |
| **Multi-worker SQLite file locking (Node/CLI)** | Interfaces & composite/in-memory managers -> `packages/php-wasm/universal/src/lib/file-lock-manager*.ts`; OS/fallback/VFS hooks -> `packages/php-wasm/node/src/lib/` (`create-file-lock-manager.ts`, `load-fs-ext.ts`, `wasm-user-space.ts`); CLI worker wiring -> `packages/playground/cli/src/run-cli.ts` | Keep `fs-ext-extra-prebuilt` in `optionalDependencies` + lazy `loadFsExt()`; preserve outside-in lock / inside-out unlock order; test with native addon present AND absent (`file-lock-manager-fallback.spec.ts`, `php-file-locking.spec.ts`). | Moving `fs-ext-extra-prebuilt` to `dependencies`; calling `Atomics.wait()` on the coordinator thread; keying fallback locks by path instead of `inode:dev:ino`; skipping lock cleanup on fd-close/exit. |
| **SQLite persistence, URL migration & sync** | OPFS/IDB backends -> `packages/playground/storage/`; `.playground-site-url` DB migration -> `packages/playground/remote/src/lib/blueprints-worker.ts`; logical SQL sync -> `packages/playground/sync/src/` | Always `flushOpfs()` migrated DB files *before* writing `.playground-site-url`; exclude `.ht.sqlite*` from raw FS journaling in `sync/src/fs.ts`; re-attach FS journal on PHP rotation. | Writing `.playground-site-url` before flushing OPFS; syncing raw `.ht.sqlite` bytes across peers; losing FS journal attachment after PHP runtime rotation. |
