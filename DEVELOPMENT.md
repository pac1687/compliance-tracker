# Development Guide

How to set up, run and test CertifyTrack locally. For product features, architecture and deployment, see [README.md](README.md).

## Prerequisites

- **Node.js 20.9 or newer.** Next.js 16 requires at least 20.9. The dev container uses Node 24.
- **npm 10 or newer**
- **PostgreSQL (optional).** The app runs without a database (see [Running without a database](#running-without-a-database)).

## Quick start

```bash
npm install
cp .env.example .env.local   # optional: edit DATABASE_URL, or delete the line to run without a database
npm run dev                  # http://localhost:3000
```

`.env*` files are gitignored, except `.env.example`.

## Database

### Running without a database

If `DATABASE_URL` isn't set, the app logs `⚠️ DATABASE_URL is not configured` and keeps its data in memory instead:

- The app starts with the 7 sample records.
- Your changes are lost when the server restarts.
- The database health pill in the UI shows that no live database is connected.

This mode is enough for UI work and for running the tests.

### Running with PostgreSQL

Set `DATABASE_URL` in `.env.local`. On the first data read, the app creates the `compliance_records` table and its indexes, and adds the 7 sample records if the table is empty (`ensureDatabaseSchema()` in `lib/db.ts`). You don't need to run the SQL from the README by hand.

Things to know:

- **SSL is always on.** `lib/db.ts` connects with `ssl: 'require'`, so a local Postgres server without SSL will fail to connect. When a query fails, the app logs the error and quietly uses the in-memory data instead. If you see `PostgreSQL query error, using local fallback store`, check this first.
- **Use Neon's pooled connection string**, the one whose hostname contains `-pooler`.
- **Standalone scripts read `.env.local` too.** `lib/db.ts` loads that file itself when `DATABASE_URL` isn't already set, so `npm test` uses the same database as `npm run dev`.

## Scripts

| Command | What it does |
|---|---|
| `npm run dev` | Starts the dev server on port 3000 |
| `npm run build` | Creates a production build |
| `npm start` | Serves the production build |
| `npm run lint` | Runs ESLint |
| `npm test` | Runs `scripts/test-phase2.mjs` with `tsx`: unit tests for the date and metric helpers, plus the server-action CRUD tests |

### ⚠️ Tests change real data

The server-action tests create, renew and delete a record, then call `resetDemoData()`, which runs **`TRUNCATE TABLE compliance_records`** and adds the sample records back. If `DATABASE_URL` is set in your shell or in `.env.local`, **every record in that database is deleted.**

To prevent this, the test script refuses to run (exit code 1) when `DATABASE_URL` is set. To test without a database, unset the variable or move `.env.local` aside:

```bash
mv .env.local .env.local.bak && npm test; mv .env.local.bak .env.local
```

To run against a database you can throw away, opt in explicitly. Never do this with production credentials:

```bash
ALLOW_DB_RESET=1 npm test
```

## Dev container (optional)

The `Dockerfile` builds a Node 24 environment with the project's dependencies, `tsx` and Claude Code already installed. It doesn't include any secrets, and `DATABASE_URL` is left unset, so the app runs on in-memory data.

```bash
docker build -t compliance-tracker-dev .
docker run -it --rm \
  -p 3000:3000 \
  -v "$PWD":/workspace \
  -v compliance-node-modules:/workspace/node_modules \
  -v claude-auth:/claude-auth \
  compliance-tracker-dev
```

- **The `node_modules` volume is required.** Without it, the bind-mounted source hides the Linux builds of SWC and Tailwind that were installed in the image.
- **The `claude-auth` volume** keeps your Claude Code login between container runs (see `docker/docker-entrypoint.sh`).
- **Inside the container,** start the server with `npm run dev -- -H 0.0.0.0` so it's reachable from the host.

## Notes for contributors

- **This is Next.js 16, and some APIs differ from earlier versions.** Read the bundled docs in `node_modules/next/dist/docs/` before changing framework code (see `AGENTS.md`).
- **Design and planning documents:** `spec.md` (technical spec), `requirements.md`, `design.md` and `tasks.md` (phase tracking).
