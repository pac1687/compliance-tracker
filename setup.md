# Agent Container Setup

How to run a coding agent (Claude Code) safely against this repo inside Docker.
This is the baseline for the course; change the container only when the agent has
a real, project-specific need for more tools, files, credentials, or network access.

## Build

From the repo root:

```powershell
docker build -t compliance-tracker-agent .
```

The image is `node:24-slim` plus git, Claude Code, `tsx`, and the project's
dependencies from `package-lock.json` (`npm ci`). Course support files live in
`docker/` (Claude settings, status line, entrypoint).

## Run

```powershell
docker run -it --rm --network bridge -v "${PWD}:/workspace" -v "claude-auth:/claude-auth" -v compliance-node-modules:/workspace/node_modules -p 127.0.0.1:3000:3000 compliance-tracker-agent
```

| Setting | Value | Why |
|---|---|---|
| Mounted path | Repo root → `/workspace` | Smallest folder the app and its config need |
| `node_modules` | Named volume `compliance-node-modules` → `/workspace/node_modules` | Keeps the image's Linux packages from being hidden by the bind mount |
| Claude login | Named volume `claude-auth` → `/claude-auth` | Persists only the Claude Code credential between runs |
| Network mode | `bridge` (Docker default) | Claude Code needs the Anthropic API; `next dev`/`build` download Google Fonts |
| Port | `127.0.0.1:3000` | Dev server reachable from this machine only, not the LAN |

Inside the container: `npm test`, `npm run lint`, `npx tsc --noEmit`, `npm run dev`.

If `package.json` changes, rebuild the image and reset the volume so it refills:

```powershell
docker volume rm compliance-node-modules
```

## Smoke test

Command (runs the integration tests in a throwaway container):

```powershell
docker run --rm --network bridge -v "${PWD}:/workspace" -v "claude-auth:/claude-auth" -v compliance-node-modules:/workspace/node_modules compliance-tracker-agent npm test
```

Output (2026-12-04):

```text
> compliance-tracker@0.1.0 test
> tsx scripts/test-phase2.mjs

⚠️ DATABASE_URL is not configured. Database operations will use fallback mode.
🧪 Starting Phase 2 Unit & Server Action Tests...

1. Testing calculateComplianceStatus...
   ✅ calculateComplianceStatus tests passed!
2. Testing formatRelativeDays...
   ✅ formatRelativeDays tests passed!
3. Testing computeMetrics...
   ✅ computeMetrics tests passed!
4. Testing Server Actions CRUD & Reset...
   - Fetched initial records: 7 records found (Live DB: false)
   - Created test record with ID: local-1796442173128
   - Renewed test record
   - Deleted test record
   - Reset demo records confirmed

🎉 ALL PHASE 2 TESTS PASSED SUCCESSFULLY!
```

## Security decisions (provisional)

**Local services.** The only service is PostgreSQL (hosted on Neon). No database
runs in the container; without `DATABASE_URL` the app uses its in-memory
fallback store, which is enough for UI, logic, and test work.

**Credentials.** The repo references one secret, `DATABASE_URL`. It is
deliberately **not** passed to the container, and `.dockerignore` keeps `.env*`
files out of the image. The test suite creates, deletes, and resets records, so
pointing it at a real database would overwrite that data. If real SQL is ever
needed, use a throwaway local Postgres with a fake password, never the Neon
production string. No Vercel, GitHub, or cloud tokens are mounted. The only
credential in the container is the Claude Code login on the `claude-auth` volume.

**Filesystem.** Only the repo root is mounted. Home directory, SSH keys, git
config, Docker config, and cloud CLI config are not. The agent can edit any file
in the repo, so review its changes with `git diff` before committing.

**Network.** Outbound network stays on because Claude Code calls the Anthropic
API and `next/font/google` fetches fonts during `dev`/`build`. `--network none`
would break both. The risk is limited by having no secrets inside the container.
The dev-server port binds to `127.0.0.1` only.

**Tools.** Removed from the course image: Python and its pip packages, OpenCode,
and ngrok (public tunnels aren't needed). Added: Node 24 (Next.js 16 needs ≥ 20.9),
`tsx` (the test script imports TypeScript with `@/` path aliases), and the
project's npm dependencies.

**Known limitations.**
- The container runs as root, because the course entrypoint stores the Claude
  login under `/root/.claude`.
- On Windows, git inside the container may report every file as changed because
  of CRLF/LF line endings (`core.autocrlf`). These are not real edits.
