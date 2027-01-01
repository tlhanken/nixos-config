# OpenSpec Specification: Applications & Server Services

## Intent & Objectives
Establish capability standards, modular option contracts, and placement rules for fleet application services, ensuring services are isolated, securely reverse-proxied, and assigned to appropriate hosts.

## Workload Placement Invariants
- **High-Compute & AI Services**: **MUST** be deployed on host `well-of-mimir-2`.
- **Media Streaming & E-Book Libraries**: **MUST** be deployed on host `galar` (where `/mnt/local/media` resides locally).
- **Local Desktop Applications**: **MUST** be packaged for workstation `sleipnir`.
- **Central Portal & Reverse Proxy**: **MUST** run on `well-of-mimir-2` to unify service ingress over Tailscale.

## Service Capabilities & Contracts

### 1. Autonomous AI Agent (`hermes.nix`)
- **Capability**: Provides a sandboxed environment for autonomous AI task execution, multi-platform messaging gateways, interactive web interface, and persistent wiki knowledge base.
- **Contract**:
  - State and agent workspaces **MUST** reside on persistent storage exported via NFS to allow remote editing from developer workstations.
  - **MUST** enable the Web Portal (`settings.web.enabled = true`) on port `8642`.
  - **MUST** enable the Telegram messaging gateway (`settings.gateway.platforms.telegram.enabled = true`) with secret environment loading.
  - Python runtime environment **MUST** include `messaging`, `web`, and `firecrawl` dependency groups.
  - **MUST** configure **Muninn** (`inputs.muninn.nixosModules.default`) as the default memory provider (`settings.memory.provider = "muninn"`).
  - **MUST** include `"memory"` in `settings.toolsets` to ensure Muninn's wiki and memory tools are exposed to the agent.
  - **MUST** configure `QMD_WIKI_DIR` pointing to the persistent workspace wiki directory (`/mnt/local/appdata/hermes/workspace/wiki`).
  - Web dashboard service **MUST** run with the effective package containing Muninn in `PYTHONPATH`.

### 2. Image Generation Pipeline (`comfyui.nix`)
- **Capability**: Runs model inference for image generation pipelines.
- **Contract**:
  - **MUST** expose standard options (`my.comfyui.enable`, `cpuOnly`, `sharedModels`, `expose`).
  - Models **MUST** be stored on the shared AI dataset (`/mnt/ai/comfyui/models`) to prevent duplicate storage bloat.

### 3. Unified Web Search & Extraction (`firecrawl.nix`)
- **Capability**: Autonomous web extraction, crawling, clean LLM-ready markdown rendering, and search scraping.
- **Contract**:
  - **MUST** be deployed on host `well-of-mimir-2` under high-compute & AI service placement invariants.
  - Multi-container stack (api, playwright-service, redis, rabbitmq, nuq-postgres) **MUST** be orchestrated via Docker Compose managed by systemd.
  - State and queue persistence **MUST** reside under `/mnt/local/appdata/firecrawl`.
  - **MUST** expose API on port `3002`.
  - **MUST** integrate with Hermes Agent as unified backend for both `web_search` and `web_extract`.
  - Operates as a headless backend service; **MUST NOT** be registered on the Fleet Dashboard (`homepage.nix`).
  - All container images **MUST** be pinned by immutable `@sha256:` digest (for `linux/amd64`) and registered in `docs/PACKAGE_LEDGER.md` with automated digest updates via `scripts/update-firecrawl.sh` (`just update-firecrawl` / `just update`).

### 4. Fleet Dashboard (`homepage.nix`)
- **Capability**: Single-pane-of-glass dashboard displaying status and links for all hosted services across the fleet, deployed on both `well-of-mimir-2` (`:80` / `:443`) and `galar` (`:80`).
- **Contract**:
  - **MUST** dynamically expose active services (ComfyUI, Forgejo, Hermes, Immich, Jellyfin, Calibre-Web, Nextcloud, Ollama / Open-WebUI, Vaultwarden, IT-Tools, God's Eye View, OpenRig, Paperless-ngx, Home Assistant, Wikipedia / Kiwix, Offline Maps / Martin, Kolibri, VS Code Server).
  - **MUST** expose a `Machines` row cross-linking `well-of-mimir-2` and `galar` (plus the Glances `gpu:amd0` card on `well-of-mimir-2` only).
  - **MUST** report ZFS-aware host disk usage (`bbytes` binary units, recursive pool usage via `zfs list`, `cputemp`, `uptime`, and `/mnt/media` alongside `/` on `galar`).

### 5. Password Management (`vaultwarden.nix`)
- **Capability**: Bitwarden-compatible password vault server.
- **Contract**: **MUST** store data on encrypted persistent storage with automated backup integration.

### 6. Code Hosting (`forgejo.nix`)
- **Capability**: Self-hosted, lightweight Git server with web UI, pull requests, issue tracking, and repository management.
- **Contract**:
  - **MUST** store state on persistent local storage (`/mnt/local/appdata/forgejo`).
  - **MUST** expose HTTP web UI on port `3000` and SSH daemon on port `2222`.
  - **MUST** be registered on the Fleet Dashboard (`homepage.nix`).

### 7. Local LLM Backend (`ollama.nix`)
- **Capability**: Serves local large language model inference via Ollama API on port `11434`.
- **Contract**:
  - State and application metadata **MUST** live on `/mnt/local/appdata/ollama`.
  - LLM weights **MUST** be stored on the shared AI dataset (`/mnt/ai/models/llm`).
  - **MUST** run `ollama-vulkan` (`>= 0.40.21` from `nixpkgs-unstable`) with Vulkan integrated GPU acceleration (`OLLAMA_VULKAN=1`, `OLLAMA_IGPU_ENABLE=1`), `video`/`render` group access, and `after`/`requires` ordering on `mnt-ai.mount`.
  - **MUST** configure flash attention (`OLLAMA_FLASH_ATTENTION=1`), `q8_0` KV cache (`OLLAMA_KV_CACHE_TYPE=q8_0`), `204800` default context length, `OLLAMA_NUM_PARALLEL=2`, and `OLLAMA_KEEP_ALIVE=15m`.
  - **MUST** declaratively preload `qwen4:35b-a3b`, `gemma4:e2b-it-qat`, and `gemma4:e4b-it-qat` via `services.ollama.loadModels` (`syncModels = false`).

### 8. Web Chat Interface (`open-webui.nix`)
- **Capability**: Provides a web interface for interacting with local LLMs hosted on Ollama.
- **Contract**:
  - State **MUST** live on `/mnt/local/appdata/open-webui`.
  - **MUST** expose Web UI on port `8080`.
  - **MUST** connect to local Ollama instance on `http://127.0.0.1:11434`.
  - **MUST** be registered on the Fleet Dashboard (`homepage.nix`).

### 9. Photo & Media Asset Management (`immich.nix`)
- **Capability**: High-performance photo and video backup, facial recognition, visual CLIP search, and multi-user photo management.
- **Contract**:
  - **MUST** store all application data, thumbnails, and database assets under `/mnt/local/appdata/immich`.
  - **MUST** expose HTTP web interface on port `2283`.
  - Curated external collections **MUST** reside under `/mnt/local/photos/<username>` with `0775` permissions granted to group `users`.
  - Native upload store **MUST** organize new assets under `/mnt/local/appdata/immich/library/<storageLabel>/{{y}}/{{MM}}/{{filename}}`.
  - **MUST** be registered on the Fleet Dashboard (`homepage.nix`).

### 10. Spatial Intelligence & 3D Earth Console (`gods-eye-view.nix`)
- **Capability**: Explorable real-time 3D Earth console aggregating live aircraft telemetry (ADS-B), vessel beacons (AIS), satellite elements, earthquakes, and CCTV.
- **Contract**:
  - Application **MUST** be packaged deterministically in `/nix/store` with Node.js 24 and pre-locked npm dependencies.
  - Ephemeral runtime **MUST** use RAM `tmpfs` (`/run/gods-eye-view`) with zero persistent writes or ZFS snapshot bloat on `/mnt/local/appdata`.
  - **MUST** run under dedicated unprivileged user `gods-eye-view` with strict systemd filesystem isolation (`ProtectSystem = "strict"`, `ProtectHome = true`).
  - **MUST** reverse-proxy port `4173` via Nginx with WebSocket support enabled.
  - **MUST** support keyless operation out-of-the-box and optionally load agenix credentials via conditional `EnvironmentFile`.
  - **MUST** be registered on the Fleet Dashboard (`homepage.nix`).

### 11. Multi-Agent Coordination Daemon (`openrig.nix`)
- **Capability**: Provides an autonomous multi-agent harness, persistent task control plane, and web dashboard for coordinating agent teams (Pi, Claude Code, and Codex).
- **Contract**:
  - **MUST** be deployed on host `well-of-mimir-2` under high-compute & AI placement invariants.
  - State, SQLite databases, and agent workspaces **MUST** reside under `/mnt/local/appdata/openrig`.
  - Systemd service **MUST** run with `KillMode = "process"` so daemon restarts do not kill active agent `tmux` sessions, and **MUST** order `after`/`wants` `tailscaled.service`.
  - Unless `services.openrig.host` is explicitly set, the daemon **MUST** use OpenRig's default multi-bind mode (`127.0.0.1` loopback + active Tailscale interface) without requiring an explicit bearer token over Tailscale.
  - **MUST** enable the web dashboard UI declaratively via `OPENRIG_UI_ENABLED` (`services.openrig.webUi = true`) so port `3030` serves the UI out-of-the-box.
  - Daemon and wrapper `PATH` **MUST** include `pi`, `procps` (`ps`), and `lsof` for `PiRuntimeAdapter` RPC seat spawning and process/database liveness checks.
  - Service user **MUST** be a member of the `kvm` group for hardware-accelerated Gondolin micro-VM sandboxing via `/dev/kvm`.
  - **MUST** expose HTTP web dashboard and RPC control plane on port `3030`.
  - **MUST** ingest agenix AI API keys via `EnvironmentFile` when available.
  - **MUST** be registered on the Fleet Dashboard (`homepage.nix`).

### 12. Document Management & OCR (`paperless.nix`)
- **Capability**: Provides document archiving, OCR indexing, and full-text search via Paperless-ngx.
- **Contract**:
  - **MUST** be deployed on host `well-of-mimir-2`.
  - State, archived media, and public consume drop directory **MUST** reside under `/mnt/local/appdata/paperless`.
  - **MUST** be backed by local PostgreSQL (`database.createLocally = true`) and a dedicated Paperless Redis server.
  - **MUST** expose HTTP web UI on port `28981` with `PAPERLESS_URL` and `PAPERLESS_CSRF_TRUSTED_ORIGINS` configured for Tailscale access.
  - **MUST** be registered on the Fleet Dashboard (`homepage.nix`).

### 13. Home Automation (`home-assistant.nix`)
- **Capability**: Provides local smart home orchestration and built-in MCP server endpoint via native Home Assistant.
- **Contract**:
  - **MUST** be deployed on host `well-of-mimir-2`.
  - State and editable configuration **MUST** reside under `/mnt/local/appdata/home-assistant` with `configWritable = true`.
  - **MUST** enable `mcp_server` (`extraComponents`) to expose `/api/mcp` for Open WebUI / Hermes integrations.
  - **MUST** expose HTTP web UI on port `8123` and be registered on the Fleet Dashboard (`homepage.nix`).

### 14. E-Book Library Server (`calibre-web.nix`)
- **Capability**: Provides Calibre-backed e-book browsing, web reading, metadata management, format conversion, and e-reader sync.
- **Contract**:
  - **MUST** be deployed on host `galar` where `/mnt/local/media/Books` resides locally to avoid SQLite-over-NFS locking hazards on `metadata.db`.
  - Application state (`app.db`) **MUST** live on `/mnt/local/appdata/calibre-web`, and the managed Calibre library **MUST** reside at `/mnt/local/media/Books/Calibre`.
  - **MUST** initialize `metadata.db` (`calibre-library-init.service`) before starting `calibre-web.service` and provide a manual `calibre-ingest` helper watching `/mnt/local/media/Books/Inbox`.
  - **MUST** expose HTTP web UI on port `8083` and be registered on the Fleet Dashboard (`homepage.nix`).

### 15. Offline Wikipedia & Knowledge Server (`kiwix.nix`)
- **Capability**: Serves offline ZIM archives (English Wikipedia `wikipedia_en_all_maxi`, WikiMed `wikipedia_en_medicine_maxi`, iFixit `ifixit_en_all`, Project Gutenberg `gutenberg_en_all`) via `kiwix-serve` (`kiwix-tools` from `nixpkgs-unstable`).
- **Contract**:
  - **MUST** be deployed on host `well-of-mimir-2`.
  - Bulk `.zim` files **MUST** reside on `/mnt/local/bulk/kiwix` (`zroot/bulk`, `com.sun:auto-snapshot = false`) and regenerate `library.xml` cleanly on startup (`kiwix-rebuild-library`).
  - **MUST** provide fail-soft manual `kiwix-update` (`just kiwix-update`, no automatic timer) using resumable `aria2c` downloads and SHA-256 verification, preserving existing local `.zim` files if an upstream source fails or is removed.
  - **MUST** expose HTTP web UI on port `8084` and be registered on the Fleet Dashboard (`homepage.nix`).

### 16. Cloud Storage & Sync (`nextcloud.nix`)
- **Capability**: Self-hosted file sync, calendar, contacts, and personal cloud via Nextcloud.
- **Contract**:
  - **MUST** be deployed on host `well-of-mimir-2` with data stored under `/mnt/local/appdata/nextcloud`.
  - **MUST** be backed by local PostgreSQL (`database.createLocally = true`) and Redis (`configureRedis = true`).
  - **MUST** read the initial `admin` password from agenix secret `nextcloud-admin-pass` (`owner = "nextcloud"`, `mode = "0400"`).
  - **MUST** bind HTTPS port `8444` only (reusing Tailscale TLS certificates from `tailscale-cert-renew` with `forceSSL = false`, matching Vaultwarden on `:8443`) so Homepage retains root HTTP `:80` and HTTPS `:443`.
  - **MUST** set `nginx.hstsMaxAge = 1` (not default 180d) so HSTS does not break plain-HTTP services sharing the hostname.
  - **MUST** be registered on the Fleet Dashboard (`homepage.nix`).

### 17. Local TTS Server (`kokoro-tts.nix`)
- **Capability**: Runs offline OpenAI-compatible Kokoro-82M TTS (`ghcr.io/remsky/kokoro-fastapi-cpu`) on port `8880` for Hermes (`well-of-mimir-2` and `sleipnir`) and Open WebUI, defaulting to `af_heart`.
- **Contract**:
  - **MUST** bind only to `127.0.0.1:8880` and `well-of-mimir-2`'s Tailscale IP (ordered `after`/`wants` `tailscaled.service`) — never expose on LAN.
  - **MUST** be tracked in `docs/PACKAGE_LEDGER.md` via `scripts/update-kokoro-tts.sh` (`just update-kokoro-tts`).

### 18. Offline Maps Tile Server (`maps.nix`)
- **Capability**: Serves local `.pmtiles`/`.mbtiles` vector tiles via `martin` (`nixpkgs-unstable`) on port `8085` from non-snapshotted `/mnt/local/bulk/maps`.
- **Contract**:
  - **MUST** include `pmtiles` CLI and fail-soft manual `maps-update` script (`just maps-update`, no auto timer).
  - **MUST** preserve existing `.pmtiles` archives when upstream metadata or extraction fails.

### 19. Offline Education Platform (`kolibri.nix`)
- **Capability**: Serves downloaded offline educational channels (Khan Academy, PhET, OpenStax, CK-12) via `learningequality/kolibri` on port `8087`.
- **Contract**:
  - **MUST** bind only to `127.0.0.1:8087` and `well-of-mimir-2`'s Tailscale IP (ordered `after`/`wants` `tailscaled.service`).
  - **MUST** mount metadata on snapshotted `/mnt/local/appdata/kolibri:/kolibri` and channel content on non-snapshotted `/mnt/local/bulk/kolibri/content:/kolibri/content`.
  - **MUST** be tracked in `docs/PACKAGE_LEDGER.md` via `scripts/update-kolibri.sh` (`just update-kolibri`).

### 20. Browser VS Code Server (`code-server.nix`)
- **Capability**: Serves browser-based VS Code (`services.code-server`) opened at `/home/tlhanken/workspace` over Tailscale TLS at `https://well-of-mimir-2.fenrir-altered.ts.net:8445`.
- **Contract**:
  - **MUST** enforce `auth = "password"` via agenix `EnvironmentFile` (`code-server-env.age` containing `PASSWORD=...`) and restrict port `8445` to `tailscale0` only.
  - **MUST** disable `recommendedProxySettings` on the nginx location and explicitly pin `proxy_set_header Host <domain>:8445` to satisfy both `gixy` and `code-server` WebSocket origin checks.

