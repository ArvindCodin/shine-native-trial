# Shine Native

Real estate website for Shine Native — a Navi Mumbai residential developer. Includes a public-facing property website and a private lead management dashboard (CRM) for the client.

## Run & Operate

- `pnpm --filter @workspace/api-server run dev` — run the API server (port 5000)
- `pnpm run typecheck` — full typecheck across all packages
- `pnpm run build` — typecheck + build all packages
- `pnpm --filter @workspace/api-spec run codegen` — regenerate API hooks and Zod schemas from the OpenAPI spec
- `pnpm --filter @workspace/db run push` — push DB schema changes (dev only)
- `pnpm --filter @workspace/scripts run seed-admin` — create the default admin user
- Required env: `DATABASE_URL` — Postgres connection string
- Required env: `SESSION_SECRET` — secret for express-session

## Stack

- pnpm workspaces, Node.js 24, TypeScript 5.9
- Frontend: React 19, Vite 7, Tailwind CSS 4, Wouter (routing), shadcn-style components
- API: Express 5
- DB: PostgreSQL + Drizzle ORM
- Validation: Zod (`zod/v4`), `drizzle-zod`
- Auth: express-session + bcryptjs
- API codegen: Orval (from OpenAPI spec)
- Build: esbuild (CJS bundle)

## Where things live

- `artifacts/mockup-sandbox/` — full Shine Native website (React/Vite) — serves at `/__mockup`
- `artifacts/api-server/` — Express API — serves at `/api`
- `lib/db/` — Drizzle schema (`leads`, `admin` tables)
- `lib/api-spec/openapi.yaml` — OpenAPI contract
- `scripts/src/seed-admin.ts` — creates the admin user

## Pages

- `/` — Homepage (hero, featured projects, NRI desk, CTA)
- `/projects` — All projects with search & filter
- `/project/:id` — Project detail (gallery, floor plans, amenities, EMI calculator, enquiry/visit forms)
- `/about` — About page with team/leadership
- `/contact` — Contact page with 3 form types (Enquiry, Book Visit, NRI Desk)
- `/admin` — Lead management dashboard (login required)

## Admin Dashboard

- Login at `/__mockup/admin`
- Default credentials: `admin` / `shinenative2026` (change after first login)
- View all leads, filter by status/type, update status, add notes

## Lead Types

- `enquiry` — General property enquiry
- `book_visit` — Site visit booking (includes preferred date)
- `nri_desk` — NRI investor enquiry
- `brochure_download` — Brochure download tracking

## Architecture decisions

- Frontend and API are separate artifacts — the API serves at `/api` and the frontend calls it via relative URLs
- Sessions stored in-memory (express-session default) — swap for `connect-pg-simple` for production persistence
- Admin auth is cookie-session based — no JWT, keeps it simple for a single-admin use case
- All project data is currently hardcoded in `src/lib/data.ts` — can be migrated to DB when a CMS is needed

## User preferences

_Populate as you build — explicit user instructions worth remembering across sessions._

## Gotchas

- The frontend lives in `artifacts/mockup-sandbox/` but is the full production website, not just a mockup
- Wouter router uses `import.meta.env.BASE_URL` as the base path (`/__mockup`) — all internal links use the wouter `Link` component
- DB push must be run after any schema changes: `pnpm --filter @workspace/db run push`
- Admin seeding only runs if the username doesn't already exist — safe to run multiple times

## Pointers

- See the `pnpm-workspace` skill for workspace structure, TypeScript setup, and package details
