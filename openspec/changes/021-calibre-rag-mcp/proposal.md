# OpenSpec Change Proposal: 021-calibre-rag-mcp

**Status**: `PROPOSED`

## Summary
Build a small, self-contained **Rust MCP server** (`calibre-rag-mcp`) hosted on `well-of-mimir-2` that incrementally indexes the **entire Calibre-Web library** (both fiction and non-fiction) into a local **SQLite hybrid index** (metadata + FTS5 keyword search + vector embeddings via local Ollama `qwen3-embedding:0.6b`), exposing provenance-rich search and read tools to **both Open WebUI and Hermes**.

## Motivation

- **Open WebUI has no native folder watcher.** Auto-syncing into Open WebUI Knowledge Collections requires custom REST API scripts, admin API key management (`enable_api_keys`), and risks diluting reference-manual retrieval with fiction chunks.
- **Whole-library search is desired** — both **fiction** (e.g., *Fahrenheit 451*, Shakespeare) and **non-fiction** (e.g., the 64 *Survival Codex* manuals) should be searchable, **as long as every hit clearly identifies its source and `fiction` vs. `non-fiction` category**.
- **One shared MCP service feeds the whole AI stack** (Open WebUI via `mcpo`/Streamable HTTP and Hermes natively), aligning with the existing MCP integration backlog in `docs/TODO.md`.
- **Zero extra network exposure or NFS mounts.** Running on `well-of-mimir-2` lets it call Ollama directly on `http://127.0.0.1:11434` while pulling books and metadata from Calibre-Web on `galar` via HTTP/OPDS (`http://galar.fenrir-altered.ts.net:8083`).

## Proposed Architecture

### 1. Placement & Data Flow
- **Host:** `well-of-mimir-2` (native NixOS systemd service + periodic incremental sync timer).
- **Upstream book source:** `galar` Calibre-Web (`/opds` feed and HTTP downloads; read-only).
- **Embedding backend:** Local Ollama on `http://127.0.0.1:11434` using `qwen3-embedding:0.6b` (already preloaded; fast on Radeon 780M Vulkan).
  - *Option:* Switchable to `qwen3-embedding:8b` via config if higher recall is desired later.
- **Storage:** `/mnt/local/appdata/calibre-rag-mcp/library.db` (single SQLite file containing metadata tables, FTS5 virtual table, and vector embeddings via `sqlite-vec` or an embedded vector table).

### 2. Indexing & Provenance Schema
- **Incremental sync:** Track `book_id`, format, and content hash/`last_modified`; only re-chunk and re-embed new or changed books.
- **Format preference:** Prefer **EPUB** (clean reflowable text with chapter boundaries); fall back to **PDF** (`pdftotext`) when no EPUB exists.
- **Chunk provenance (stored on every chunk):**
  - `book_id`, `title`, `authors`, `tags`, `shelves`, `format`, `location` (chapter title or page range)
  - **`category`:** `"fiction" | "non-fiction" | "unknown"` (read directly from Calibre's `Fiction` / `Non-Fiction` tags).
  - **`reliability`:** e.g., `"official"` when tagged `Official Guidance` (U.S. Army, CDC, FEMA, Ready.gov, NWS, NPS, OSHA, USDA, USFS, EPA, CFPB), `"fiction"` for `Fiction`, or `"general"` otherwise.
- **Retrieval:** Hybrid search combining **SQLite FTS5** (exact quotes, manual codes like `FM 3-25.26`, names, dosages) and **cosine vector similarity** (paraphrased semantic queries), merged via **Reciprocal Rank Fusion (RRF)**.

### 3. MCP Tool Surface
- `search_library(query, category?, shelf?, tag?, author?, limit?)`
  - Returns ranked snippets with **full citation** (`title`, `authors`, `category`, `tags`, `shelves`, `format`, `location`, `score`).
- `get_book_metadata(book_id)`
  - Full metadata record and available formats.
- `read_book_section(book_id, location)`
  - Returns full chapter/page text (bounded) when a snippet needs surrounding context.
- `list_shelves()` / `list_tags()`
  - Lets agents discover valid filters dynamically.

### 4. Packaging & Repo Hygiene
- Implement as a small standalone Rust flake repository (following the `muninn` pattern in `flake.nix`), **or** register under `docs/PACKAGE_LEDGER.md` with an updater script if kept out-of-flake.
- Add a NixOS module (`nix/modules/apps/calibre-rag-mcp.nix`) running on `well-of-mimir-2` (Tailscale-only binding).
- Wire endpoint into Open WebUI (`Admin Panel → Settings → External Tools`, via `mcpo` or Streamable HTTP) and Hermes (`services.hermes-agent.settings`).

## Open Questions
1. **Repo layout:** Separate small GitHub flake repo (like `muninn`) vs. in-repo Nix derivation?
2. **Vector storage:** `sqlite-vec` (single file, minimal deps) vs. pure-Rust cosine scan in SQLite BLOBs (zero C extension build issues in Nix; fast enough up to ~100k chunks)?
3. **Embedding model:** Start with `qwen3-embedding:0.6b` (fast) or `qwen3-embedding:8b` (higher quality)?
4. **Shelves sync:** Calibre-Web's `/opds` feed exposes tags/authors/titles; confirm whether per-user/public **shelves** should be fetched via OPDS shelf URLs or read-only `app.db` sync.
5. **Auth:** Calibre-Web currently requires login for UI — confirm whether OPDS requires credentials (if so, store a dedicated read-only service user password in agenix, never inline in Nix).

## Verification Plan
1. Incremental sync indexes all 74 current books (10 fiction + 64 *Survival Codex* non-fiction) cleanly with accurate `category` labels.
2. Re-running sync with no changes skips all 74 books (0 re-embeds).
3. Hybrid queries return accurate hits:
   - Exact manual code (`FM 3-25.26`) → returns Land Navigation (`non-fiction`).
   - Paraphrased emergency query (`trench foot`) → returns cold-injury guidance (`non-fiction`).
   - Fiction query with `category="fiction"` → returns *Fahrenheit 451* / Shakespeare (`fiction`), with zero cross-contamination when filtered.
4. Both Open WebUI and Hermes can invoke `search_library` and cite source title + category.
5. `just check` (`nix flake check`) passes cleanly.

## Current State
- **Proposal only** — no code, Nix modules, or services created yet.
- Current Calibre-Web library on `galar` has **74 unique books** cleanly tagged and organized into `Classics` (10) and `Preparedness` (64).
