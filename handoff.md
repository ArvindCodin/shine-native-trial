# Shine Native — Project Handoff

## What This Is

A full real estate website built for **Shine Native**, a residential property developer in Navi Mumbai. The client plans to use this as their public-facing marketing site and private CRM to manage incoming leads.

The owner is building this to sell to the Shine Native business. It needs to look professional, work end-to-end (forms save to a real database), and be deployable.

---

## Big Picture Goal

- Public website: marketing pages, project listings, individual project detail pages with enquiry/visit booking forms, EMI calculator, WhatsApp button, NRI Desk section
- Admin CRM: private dashboard (login required) to view all incoming leads, filter by status/type, update status, add notes
- Everything connected to a real PostgreSQL database

---

## Live URLs (Dev)

- Website: `https://d707fe43-f159-49ff-ba05-34dbdb912dee-00-vid7aajvjnyd.spock.replit.dev/`
- Admin: `https://d707fe43-f159-49ff-ba05-34dbdb912dee-00-vid7aajvjnyd.spock.replit.dev/admin`
- Admin login: `admin` / `shinenative2026`

---

## Monorepo Structure

```
artifacts/
  mockup-sandbox/     ← Full Shine Native website (React/Vite) — serves at /
  api-server/         ← Express API — serves at /api
lib/
  db/                 ← Drizzle ORM schema (leads + admin tables)
  api-spec/           ← OpenAPI spec (openapi.yaml) + Orval codegen config
  api-client-react/   ← Generated React Query hooks (from codegen)
  api-zod/            ← Generated Zod schemas (from codegen)
scripts/
  src/seed-admin.ts   ← Creates default admin user (safe to run multiple times)
```

---

## Frontend — `artifacts/mockup-sandbox/`

**Stack:** React 19, Vite 7, Tailwind CSS 4, Wouter (routing), shadcn-style components

### Pages

| Route | File | Notes |
|---|---|---|
| `/` | `src/pages/HomePage.tsx` | Hero, stats, featured projects, NRI section, CTA |
| `/projects` | `src/pages/ProjectsPage.tsx` | All projects, search + filter by status/config |
| `/project/:id` | `src/pages/ProjectDetailPage.tsx` | Gallery, floor plans, amenities, EMI calc, forms |
| `/about` | `src/pages/AboutPage.tsx` | Company story, team/leadership |
| `/contact` | `src/pages/ContactPage.tsx` | 3 form types: Enquiry, Book Visit, NRI Desk |
| `/admin` | `src/pages/AdminPage.tsx` | Lead dashboard — login-gated |

### Key Components

- `src/components/Layout.tsx` — navbar + footer wrapper (logo, nav links, WhatsApp button)
- `src/components/LeadForm.tsx` — reusable form used on Contact + Project Detail pages; POSTs to `/api/leads`
- `src/components/EmiCalculator.tsx` — client-side EMI calculator widget
- `src/components/ui/` — full shadcn-style component library

### Data

- `src/lib/data.ts` — all project data is **hardcoded here** (Project interface + `projects` array)
  - 3 sample projects: Shine Greenfields, Shine Heights, Shine Marina Bay
  - Each has: id, name, location, status, configurations, price range, images (Unsplash URLs), amenities, floor plans, RERA number, highlights
  - **When the client wants to add/edit projects, this is the file to update**
  - Images are currently Unsplash placeholder URLs — replace with real photos when available

- `src/lib/api.ts` — thin wrapper for API calls to `/api/...`

### Routing Notes

- Wouter router uses `import.meta.env.BASE_URL` as its base (currently `/`)
- All internal links use the wouter `<Link>` component — do NOT use plain `<a href>` for internal navigation
- The router setup is in `src/App.tsx`

### Logo

- File: `public/shine-native-logo.png`
- Used in: navbar (`Layout.tsx`), footer (`Layout.tsx`), admin panel (`AdminPage.tsx`)
- Original uploaded as: `attached_assets/shinenation_1779892097917.png`

---

## Backend — `artifacts/api-server/`

**Stack:** Express 5, Pino logger, esbuild (CJS bundle)

### Endpoints

| Method | Path | Auth | Purpose |
|---|---|---|---|
| `GET` | `/api/healthz` | No | Health check |
| `POST` | `/api/leads` | No | Submit a lead (from public forms) |
| `GET` | `/api/leads` | Yes | List leads with pagination + filters |
| `PATCH` | `/api/leads/:id` | Yes | Update lead status or notes |
| `POST` | `/api/auth/login` | No | Login (sets session cookie) |
| `POST` | `/api/auth/logout` | Yes | Logout (destroys session) |
| `GET` | `/api/auth/me` | No | Check current session |

### Auth

- Session-based auth using `express-session` + `bcryptjs`
- Sessions stored in-memory (fine for dev/single-server; swap `connect-pg-simple` for production persistence)
- `requireAuth` middleware in `src/middleware/auth.ts` — used on all admin-only routes
- Single admin user stored in the `admin` table in Postgres

### Files

- `src/app.ts` — Express app setup (middleware, routes, CORS)
- `src/index.ts` — server entry point
- `src/routes/leads.ts` — leads CRUD
- `src/routes/auth.ts` — login/logout/me
- `src/routes/health.ts` — health check
- `src/lib/logger.ts` — Pino logger singleton

**Important:** Never use `console.log` in server code — use `req.log` in route handlers and the `logger` singleton elsewhere.

---

## Database — `lib/db/`

**Stack:** PostgreSQL (Replit managed), Drizzle ORM

### Schema

**`leads` table** (`lib/db/src/schema/leads.ts`):
```
id            serial PK
name          text NOT NULL
email         text
phone         text NOT NULL
message       text
project_name  text
project_id    text
lead_type     enum: enquiry | book_visit | nri_desk | brochure_download
status        enum: new | contacted | in_progress | converted | not_interested
notes         text
visit_date    text
source        text
created_at    timestamp
updated_at    timestamp
```

**`admin` table** (`lib/db/src/schema/admin.ts`): id, username, password_hash, created_at

### DB Commands

```bash
pnpm --filter @workspace/db run push          # push schema changes to DB (dev only)
pnpm --filter @workspace/scripts run seed-admin  # create admin user (safe to re-run)
```

---

## API Codegen

The `lib/api-spec/openapi.yaml` is the OpenAPI contract. Codegen generates:
- `lib/api-client-react/src/generated/` — React Query hooks
- `lib/api-zod/src/generated/` — Zod schemas

To regenerate after changing the spec:
```bash
pnpm --filter @workspace/api-spec run codegen
```

---

## Environment Variables / Secrets

Both are already configured in Replit Secrets:
- `DATABASE_URL` — Postgres connection string (Replit managed PostgreSQL)
- `SESSION_SECRET` — secret for express-session

---

## Workflows (Dev Servers)

| Workflow | Command | Port | Serves |
|---|---|---|---|
| Shine Native Website | `pnpm --filter @workspace/mockup-sandbox run dev` | 3000 | `/` |
| API Server | `pnpm --filter @workspace/api-server run dev` | 8080 | `/api` |

---

## What's Done

- [x] All public pages built (Home, Projects listing, Project Detail, About, Contact)
- [x] Lead forms connected to real API + database
- [x] EMI calculator
- [x] WhatsApp floating button
- [x] NRI Desk section
- [x] Admin CRM dashboard (login, view leads, filter, update status, add notes)
- [x] Logo integrated throughout
- [x] Session-based admin auth
- [x] PostgreSQL schema + migrations applied
- [x] Admin user seeded
- [x] Deployed dev server running at root `/`

---

## What Still Needs Doing (Suggested Next Steps)

1. **Real project content** — replace Unsplash images with actual Shine Native project photos; update `src/lib/data.ts` with real project names, prices, RERA numbers
2. **Email notifications** — send an email to the client whenever a new lead is submitted (consider Resend or Nodemailer + SMTP)
3. **CSV export** — add a "Download CSV" button on the admin leads page
4. **Testimonials section** — add customer quotes to the homepage
5. **Brochure download flow** — currently shows an alert; should show a lead capture form first, then trigger a PDF download
6. **SEO / meta tags** — per-page title + OG tags for social sharing
7. **Production sessions** — swap in-memory sessions for `connect-pg-simple` before going live
8. **Deploy** — hit "Publish" in Replit to get a permanent `.replit.app` URL

---

## Common Gotchas

- The frontend lives in `artifacts/mockup-sandbox/` — this is the full production website, not a throwaway prototype. The name is historical.
- Wouter uses `import.meta.env.BASE_URL` as the base path. Always use `<Link>` for internal navigation, never raw `<a>` tags.
- After any DB schema change, run `pnpm --filter @workspace/db run push` to apply it.
- The API server builds with esbuild before starting — `pnpm --filter @workspace/api-server run dev` does build + start together.
- All project data is hardcoded in `src/lib/data.ts` — there is no CMS yet. To add or change projects, edit that file directly.
- The admin seeding script only creates the user if it doesn't already exist — safe to run multiple times.
