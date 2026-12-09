# Project notes

## What this is

Cove — a Discord-style community app: accounts and profiles, servers/channels, live text chat with Markdown and uploads, DMs/friends, invites, threads/forums, roles and moderation, webhooks, and WebRTC voice/video/screen share.

## Stack and run

- Bun + SQLite (`bun:sqlite`) backend in `server/`, React + Vite client in `src/`, shared API types in `shared/types.ts`.
- `bun run start` serves the built client, API, uploads, and WebSocket from one Bun server on `$PORT` (default 3001).
- `bun run dev` runs the API on 3001 with file watching plus Vite on 3000 with `/api`, `/uploads`, `/ws` proxied.
- Build with `./node_modules/.bin/vp build`; typecheck with `./node_modules/.bin/tsc -b`.
- Preview runs `bun server/index.ts` after a build. The SPA and API share an origin, so no CORS or proxy is needed in production mode.

## Data

- SQLite database: `data/cove.db` (ignored by git, seeded on first boot).
- Uploads: `uploads/` (ignored except `.gitkeep` and seeded demo art).
- Demo login: `aria` / `cove1234`. Other seeded logins: `jun`, `nico`, `sol`, `mika` with the same password.
- `server/db.ts` owns schema + seed. It refuses to seed twice, so delete `data/cove.db*` to reset the demo.

## Decisions worth keeping

- Auth is an HttpOnly, SameSite=Lax session cookie (`cove_session`); sessions live in SQLite and last 30 days.
- Presence and chat use one WebSocket at `/ws`; the client reconnects automatically.
- Voice/video/screen share is a peer-to-peer WebRTC mesh signalled over the chat WebSocket. `useVoice` keeps one `RTCPeerConnection` per remote user and swaps the video sender track for camera/screen.
- Server roles are ranked `member < moderator < admin < owner`; channel visibility and send permissions are enforced server-side in `server/service.ts`.
- Seed users with a non-offline status are treated as present in bootstrap for a lively demo community. Real users are marked offline when their last socket/session closes.
- Webhook tokens are returned only once at creation; existing webhook records expose an empty token.
- Markdown is rendered through a small, escaping-first renderer (`src/components/Markdown.tsx`), not raw HTML.
- Keep the visual language: deep marine greens, apricot accents, sea-glass statuses, Bricolage Grotesque display + Onest body, rounded-square avatars.

## Unread, search, history (added)

- Unread counts live in `read_states` (`channel_id`, `user_id`, `last_read_at`), computed in `getUnreadCounts` and attached to every channel/thread/DM bundle as `unreadCount`. The client marks a channel read via `POST /api/channels/:id/read` on open and on incoming messages while the tab is visible.
- `GET /api/channels/:id/messages` supports `?before=<createdAt>` (60 at a time plus `hasMore`) and `?focus=<messageId>` (a window around a specific message) for search jumps.
- `GET /api/servers/:id/search?q=` returns `SearchHit[]` across channels the caller can see. The client opens it with `⌘K` / `Ctrl+K`.
- Bans: `GET /api/servers/:id/bans` and `DELETE /api/servers/:id/bans/:userId`. Banning already blocks rejoin through invites.
- `POST /api/servers/:id/leave` (owners rejected) and `DELETE /api/servers/:id` (owner only) emit `server:delete` / `member:remove` so open clients drop the server immediately.
- `POST /api/me/password` verifies the current password, rehashes, and signs out other sessions.
- WebSocket handlers in `src/App.tsx` read live values through refs (`activeChannelRef`, `serverIdRef`, `meIdRef`, `modeRef`, `bootRef`); keep that pattern when adding event cases, since the subscribe effect is not re-created on selection changes.
- Verification helpers mutate demo data: `bun scripts/verify.ts`, `bun scripts/verify-gaps.ts`, `bun scripts/verify-removal.ts`. Delete `data/cove.db*` afterwards to restore the seed.

## Packaging

- `README.md` is the user-facing doc; keep install/run steps and the demo login accurate.
- Config env vars: `PORT` (default 3001), `COVE_DB` (default `data/cove.db`), `COVE_UPLOAD_DIR` (default `uploads`). `server/paths.ts` owns the uploads directory so API and static serving agree.
- `vite.config.ts` intentionally has no JS lint plugins; the `vite-plus` Oxlint plugin crashes on this VM. `vp lint` should stay crash-free (warnings only).
- A clean copy (no `node_modules`, `dist`, `data`) installs with `bun install --frozen-lockfile`, then `tsc -b`, `vp build`, and `bun start`; verified with a custom `COVE_DB` and `COVE_UPLOAD_DIR`.

## Launchers

- `start.bat` (Windows, CRLF line endings) and `start.sh` (macOS/Linux, executable) do install → build-if-needed → serve → open browser. Keep both in sync when the start flow changes; `start.bat` must stay CRLF.
- `scripts/dev.ts` names `vp.cmd` on Windows because package-manager shims are `.cmd` there.
- Server default port is 3000 with no env var needed. `bun start` should work from a fresh unzip with zero configuration.

## Port handling

- `scripts/launch.ts` (run by both launchers as `bun run launch`) probes for a free port from 3000 upward, prints which one it chose, opens the browser, and starts `server/index.ts` with that port. It ignores a stale ambient `PORT` and honors `COVE_PORT` instead, so another local app on 3000 (e.g. a different project) can't hijack the browser tab.
- `start.bat` falls back to `%USERPROFILE%\.bun\bin\bun.exe` because a freshly installed Bun isn't on the PATH of the window that installed it.
- Set `COVE_NO_OPEN=1` to test launchers headlessly.

## Launcher reliability (Windows)

- `scripts/launch.ts` imports `server/index.ts` in the **same process** instead of spawning a child. Child-process spawning was the silent failure on Windows (window flashes, nothing opens); don't reintroduce it.
- The launcher appends diagnostics to `cove-log.txt` next to `start.bat` (platform, chosen port, import stages, uncaught errors). `start.bat` points the user at that file when a step fails. `cove-log.txt` is gitignored.
- `start.bat` prints a pause on every failure path so the window can't vanish before the user reads it.
- `start.bat` must keep CRLF line endings; it also falls back to `%USERPROFILE%\.bun\bin\bun.exe`.

## Windows path bug (fixed)

- Never derive a filesystem path from `new URL(...).pathname`: on Windows that becomes `/C:/Users/...` and `mkdirSync` fails with `EPERM ... 'C:'`. Use `join(import.meta.dir, ...)` or `fileURLToPath`.
- `server/db.ts` builds `data/cove.db` with `join(import.meta.dir, "..", "data", "cove.db")` and wraps the folder creation in a friendly error that names the folder.
- `scripts/dev.ts` spawns children via `process.execPath` + a `join(...)` path to `node_modules/vite-plus/bin/vp`; bare `bun`/`vp.cmd` lookups are unreliable without a shell on Windows.
- Launcher log `cove-log.txt` is truncated once it passes 200 KB.
- README warns against running inside OneDrive/synced folders (SQLite locking while sync runs).

## Hosting

- `Dockerfile` builds the client in a Bun image then copies `dist/`, `server/`, `shared/`, `uploads/` into a slim runtime. Data lives at `/data` (volume): `COVE_DB=/data/cove.db`, `COVE_UPLOAD_DIR=/data/uploads`.
- Build scripts use `bun x tsc` / `bun x vp` so the image needs no Node.
- Host configs: `railway.json`, `render.yaml`, `fly.toml`; full instructions in `docs/DEPLOY.md`.
- Deployed instances must run **a single replica** (SQLite + in-process WebSocket hub) with a persistent disk.
- `COVE_DEMO_PASSWORD` overrides the seeded password; `COVE_DEMO_LOGINS=0` hides the demo card (public `GET /api/config` reports it); `COVE_SEED=0` skips the demo community.
- `server/paths.ts` copies the two seed SVGs into a mounted uploads dir so demo attachments don't 404.
- `scripts/check-deploy.ts` (BASE env) smoke-tests login + WebSocket against a deployed URL.
- Never delete `data/cove.db-wal` while the server is running: the database file can be left with zero tables. Stop the process first, then delete the whole `data/` folder; startup reseeds.
- Session cookies gain `Secure` automatically when the request arrived over HTTPS (`X-Forwarded-Proto` or an https URL), so hosted deployments behind a TLS proxy are safe while localhost stays cookie-friendly.

## Cloudflare Workers port

- `server/engine.ts` + `server/uploads.ts` are runtime seams: `db` delegates to whatever engine is installed, and uploads go through a store. Bun entry (`server/index.ts`) installs `BunEngine`/`bunUploads`; the Worker installs DO-SQLite equivalents.
- `server/password.ts` uses PBKDF2 via WebCrypto so hashing works on Workers; legacy argon2id hashes still verify on Bun. Existing local `data/cove.db` logins keep working.
- `server/db.ts` no longer creates the database or runs pragmas at import time; call `initDb({ seed, demoPassword })`. Bun entry awaits it on boot; the DO constructor awaits it inside `blockConcurrencyWhile`.
- `worker/` holds the Worker: `index.ts` (router + SPA fallback), `app.ts` (one `CoveApp` Durable Object holding SQLite, sockets, voice rooms), `sql-engine.ts`, `blob-store.ts`. `wrangler.jsonc` declares ASSETS + `new_sqlite_classes` migration.
- Verified locally with `wrangler dev`: `/api/health`, `/api/config`, login and bootstrap all work under workerd.
- Verified with two live clients under `wrangler dev`: ready/presence events, message:new delivery, typing, voice:state for two participants, voice:signal relay, ping/pong, uploads (blob store), and search escaping.
- `worker/` is covered by `tsconfig.worker.json` (part of `tsc -b`) with locally declared Cloudflare globals in `worker/cloudflare.d.ts` — no `@cloudflare/workers-types` dependency needed.
- Seed demo images live in `public/seed/` and `worker/index.ts` maps `/uploads/seed-*.svg` to them, because the blob store starts empty.
- Scripts: `bun run worker:dev`, `worker:deploy` (builds first), `worker:dry`.
- `scripts/check-live.ts` (`BASE=...`, `COVE_PASSWORD=...`) is the two-client realtime check for any deployment; `scripts/check-deploy.ts` is the lighter login+ready check.
- Workers have no `process.env`; `server/env.ts` keeps an injected store, `setEnv()` is called in the DO constructor so `COVE_DEMO_PASSWORD` / `COVE_DEMO_LOGINS` / `COVE_SEED` work. Without a password the Worker logs a warning and seeds the public demo password.
- `scripts/check-invite.ts` proves the friend flow (owner invite -> signed-out preview -> register -> join -> post -> owner sees member). Verified on both Bun (`:3000`) and `wrangler dev` (`:8791`). Package scripts: `check:deploy`, `check:live`, `check:invite` (all take `BASE` and `COVE_PASSWORD`).
- `wrangler.jsonc` declares `secrets.required: ["COVE_DEMO_PASSWORD"]`, so Publish refuses to ship without it. Verified via `wrangler dev --var COVE_DEMO_PASSWORD=...`: custom password 200, `cove1234` 401, demo card hidden.
