# OpenSpec Tasks: 021-calibre-rag-mcp

## Design Decisions

- [ ] 1. Decide repo layout: standalone Rust flake repo (like `muninn`) vs. in-repo package registered in `docs/PACKAGE_LEDGER.md`.
- [ ] 2. Decide vector backend: `sqlite-vec` vs. in-process cosine scan over SQLite `BLOB` embeddings (simpler Nix build, fast up to ~100k chunks).
- [ ] 3. Pick default embedding model: `qwen3-embedding:0.6b` (fast) vs. `qwen3-embedding:8b` (higher quality).
- [ ] 4. Verify whether Calibre-Web `/opds` requires authentication and whether public shelves are exposed cleanly over OPDS.

## Implementation

- [ ] 5. Scaffold Rust MCP server (`rmcp` or `axum` Streamable HTTP) with SQLite schema (books, chunks, FTS5, embeddings, provenance incl. `category`).
- [ ] 6. Implement incremental sync: fetch metadata + EPUB/PDF from `galar:8083`, extract text (`zip` + HTML strip for EPUB; `pdftotext` for PDF), chunk, embed via `http://127.0.0.1:11434`.
- [ ] 7. Implement hybrid search (FTS5 + vector cosine via RRF) and MCP tools (`search_library`, `get_book_metadata`, `read_book_section`, `list_shelves`, `list_tags`).
- [ ] 8. Package in Nix and add `nix/modules/apps/calibre-rag-mcp.nix` on `well-of-mimir-2` (service + periodic sync timer, state under `/mnt/local/appdata/calibre-rag-mcp`).
- [ ] 9. Wire MCP endpoint into Open WebUI (`External Tools` / `mcpo`) and Hermes (`services.hermes-agent.settings`).

## Verification

- [ ] 10. Confirm full initial index of all 74 books (10 `fiction`, 64 `non-fiction`) and that a second sync re-embeds 0 unchanged books.
- [ ] 11. Test exact keyword, semantic paraphrase, and `category`-filtered queries end-to-end from both Open WebUI and Hermes.
- [ ] 12. Run `just check` (`nix flake check`) cleanly and update `openspec/specs/apps-and-services.md` / `docs/TODO.md`.
