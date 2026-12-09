# Cove

A Discord-style chat app for small communities: servers, text and voice channels, DMs, threads, forums, roles, moderation, and peer-to-peer voice/video/screen share.

Built with **React 19 + Vite** on the client and **Bun + SQLite** on the server. One process serves the app, the REST API, uploads, and the WebSocket, so there is no CORS or proxy setup.

---

## Put this on GitHub

`cove-repository.zip` is a clean copy of the source (no installed packages, no database, no uploads, no secrets) with the files at the top level of the archive.

**Without Git installed:** create an empty repository at [github.com/new](https://github.com/new), open it, choose **Add file → Upload files**, and drag the *contents* of the extracted folder in (or drag `cove-repository.zip` itself — GitHub unpacks it). Commit.

**With Git installed:**

```sh
git init
git add .
git commit -m "Cove: chat app with servers, DMs, and voice"
git branch -M main
git remote add origin https://github.com/YOUR-NAME/cove.git
git push -u origin main
```

`.gitignore` already excludes `node_modules/`, `dist/`, `data/`, `uploads/`, and `.wrangler/`. Verify a checkout works with `bun install && bun run build`, then deploy from the repo with `bun run worker:deploy` (see [docs/DEPLOY.md](docs/DEPLOY.md)) or connect it to Render/Railway.

---

## Requirements

- [Bun](https://bun.sh) **1.4.x** (the server uses `bun:sqlite`, `Bun.password`, and Bun's HTTP server)
- Node isn't required

## Run it

### Easiest: double-click

| Your computer | Do this |
| --- | --- |
| Windows | Double-click **`start.bat`** |
| macOS / Linux | Double-click **`start.sh`**, or run `bash start.sh` in Terminal |

The launcher installs dependencies and builds the app the first time, then opens Cove in your browser. Leave the window open while you use Cove; close it (or press Ctrl+C) to stop.

It uses port **3000** when it's free. If another program already holds that port (common when you have other local projects), Cove quietly moves to the next free port and opens the correct address — the window prints the URL it chose.

On Windows, if Bun isn't installed yet, the launcher tells you the one PowerShell command to run — install it, then double-click `start.bat` again.

If the window closes without doing anything, open **`cove-log.txt`** in the same folder: it records what the launcher tried and what went wrong.

**Windows tip:** put the Cove folder somewhere simple like `C:\Cove`. Inside OneDrive or a synced Documents folder, Windows can lock the SQLite files while it syncs, which shows up as random "database is locked" errors.

### Or from a terminal

```sh
bun install
bun run build     # typechecks, then builds the client into dist/
bun start         # http://localhost:3000
```

On the very first start the server creates `data/cove.db` and seeds the demo community.

**Demo account:** `aria` / `cove1234`
Other seeded people: `jun`, `nico`, `sol`, `mika` — same password. Sign in as two of them in separate browser profiles to try DMs, friend requests, and voice.

### Development

```sh
bun run dev
```

Runs Vite with hot reload and the API server together. Open http://localhost:3000. The API listens on 3001 in dev, so change `API_PORT` only if that's taken.

### Configuration

| Variable | Default | Purpose |
| --- | --- | --- |
| `PORT` | `3000` | HTTP + WebSocket port |
| `COVE_DB` | `data/cove.db` | SQLite file location (parent folders are created) |
| `COVE_UPLOAD_DIR` | `uploads` | Where attachments and avatars are stored |
| `COVE_DEMO_PASSWORD` | `cove1234` | Password for the seeded demo personas; set your own before hosting |
| `COVE_DEMO_LOGINS` | on | Set to `0` to hide the "Use demo account" card |
| `COVE_SEED` | on | Set to `0` for an empty install with no demo community |

Reset the demo by **stopping the server**, deleting the `data` folder, then starting again. Deleting `cove.db-wal` while the server runs discards recent writes.

`bun start` uses `PORT` if you set it (default 3000) and stops if that port is taken. The double-click launchers handle busy ports for you; to force a port through the launcher, set `COVE_PORT`.

## Put it online

The app needs a long-running process with a persistent disk and WebSockets, so it runs on Railway, Render, Fly.io, or any small VPS — not on static or edge-only hosts.

The repo ships a `Dockerfile` plus ready-made config for each host. Step-by-step instructions, including the invite flow and backups, are in **[docs/DEPLOY.md](docs/DEPLOY.md)**.

### Or publish it on Cloudflare Workers

`wrangler.jsonc` + `worker/` run the same backend inside a single Durable Object, which gives you a free `*.workers.dev` URL with no server to manage:

```sh
bun run worker:deploy
```

Set a demo password first with `bunx wrangler secret put COVE_DEMO_PASSWORD`. Local preview of the same runtime: `bun run worker:dev`.

This path is verified end to end in a local Workers runtime: sign-in, servers, uploads, live messages, typing, presence, voice room state, and WebRTC signal relay. It runs as one Durable Object, which suits a friend group rather than a huge community.

The short version on Railway: push to GitHub, deploy the repo, add a volume mounted at `/data`, set `COVE_DEMO_PASSWORD` and `COVE_DEMO_LOGINS=0`, generate a domain.

---

## What's in it

**Accounts** — email-free sign-up with a username and password, session cookies (HttpOnly, 30 days), profiles with avatar upload, bio, custom status, and presence (online / idle / do not disturb). Password changes are available in the profile dialog and sign out your other sessions.

**Servers** — create or invite yourself into a server, with text, voice, and forum channels. Channels can require a minimum role to view or post. Per-server roles are ranked member → moderator → admin → owner and enforced on the server, not just in the UI.

**Chat** — Markdown (escaping-first, no raw HTML), emoji reactions, replies, editing, deletion, pinning, and file uploads. Typing indicators, unread badges per channel/thread/DM, a `(n)` count in the tab title, lifetime read state, and "load earlier messages" paging.

**Search** — `⌘K` / `Ctrl+K` searches every message you have access to in the current server and jumps to the match, highlighted in place.

**Threads and forums** — start a thread off any message, or use a forum channel where each post is its own thread.

**DMs and friends** — one-to-one and group DMs, a friends list with requests, blocking, and unread badges.

**Voice, video, screen share** — drop-in voice channels with mute, deafen, and speaking indicators; camera and screen share with track swapping. Signalling rides the chat WebSocket; media is peer-to-peer, so it works on a LAN or with host candidates, but **there is no TURN server** — restrictive NATs may fail to connect.

**Moderation** — kick, ban (with a reason and a bans list where you can lift bans), timeouts, a word/spam filter, an audit log, and expiring invite links. Owners can delete a server; members can leave one.

**Bots** — per-server incoming webhooks. The token is shown once at creation and never again.

---

## Project layout

```
server/        Bun HTTP server, REST API, WebSocket, SQLite schema + queries
shared/        Types shared by server and client
src/           React app (views, components, hooks, styles)
scripts/       Dev runner and end-to-end verification scripts
uploads/       Attachments and avatars (writable, gitignored)
data/          SQLite database (created on first run, gitignored)
```

## Verification scripts

These hit a **running** server at `http://127.0.0.1:3000` and **mutate demo data**. Reset the database afterwards.

```sh
bun start &                  # or bun run dev
bun scripts/verify.ts        # full end-to-end: auth, chat, WS, roles, invites, webhooks, voice signalling
bun scripts/verify-gaps.ts   # unread counts, search, paging, bans, leave/delete, password rotation
bun scripts/verify-removal.ts # live kick + server-delete events over the WebSocket
```

## Notes and limits

- Voice is a peer-to-peer mesh (roughly six people is comfortable). No TURN, no SFU, no recording.
- Noise suppression uses the browser's built-in constraint; there is no custom DSP.
- One video track per person: turning on screen share replaces your camera feed.
- Channel permissions are minimum-role based rather than full per-role allow/deny overrides.
- The stack needs a long-running Bun process plus persistent SQLite and WebSocket support, so it won't run on an edge/worker-only host without a server-layer rewrite. A small VM, Railway, Fly.io, or Render works.
