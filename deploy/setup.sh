#!/bin/bash
# Shine Native Deploy Setup Script
# Run this from project root: bash deploy/setup.sh
# It creates deploy/web/ and deploy/api/ ready for GitHub push

set -e

echo "=== Setting up deploy folders ==="
rm -rf deploy/web deploy/api
mkdir -p deploy/web deploy/api

# ==========================================
# FRONTEND (Vercel)
# ==========================================
echo "[1/4] Copying frontend..."
cp -r artifacts/mockup-sandbox/* deploy/web/

# Remove mockup preview plugin reference (not needed for production)
sed -i 's/import { mockupPreviewPlugin } from "\.\/mockupPreviewPlugin";//g' deploy/web/vite.config.ts
sed -i 's/mockupPreviewPlugin(),//g' deploy/web/vite.config.ts

# Make PORT and BASE_PATH optional for Vercel build
sed -i 's/if (!rawPort) {/const rawPort = process.env.PORT || "3000";/g' deploy/web/vite.config.ts
sed -i '/throw new Error(/,/);/d' deploy/web/vite.config.ts
sed -i 's/if (!basePath) {/const basePath = process.env.BASE_PATH || "\/";/g' deploy/web/vite.config.ts

# Fix API base URL to use env var
cat > deploy/web/src/lib/api.ts << 'EOF'
const BASE = import.meta.env.VITE_API_URL || "/api";

async function apiFetch<T>(path: string, opts?: RequestInit): Promise<T> {
  const res = await fetch(`${BASE}${path}`, {
    credentials: "include",
    headers: { "Content-Type": "application/json", ...opts?.headers },
    ...opts,
  });
  if (!res.ok) {
    const body = await res.json().catch(() => ({}));
    throw new Error(body.error || `HTTP ${res.status}`);
  }
  return res.json() as Promise<T>;
}

export type LeadType = "enquiry" | "book_visit" | "nri_desk" | "brochure_download";
export type LeadStatus = "new" | "contacted" | "in_progress" | "converted" | "not_interested";

export interface Lead {
  id: number;
  name: string;
  email?: string | null;
  phone: string;
  message?: string | null;
  projectName?: string | null;
  projectId?: string | null;
  leadType: LeadType;
  status: LeadStatus;
  notes?: string | null;
  visitDate?: string | null;
  source?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface CreateLeadPayload {
  name: string;
  email?: string;
  phone: string;
  message?: string;
  projectName?: string;
  projectId?: string;
  leadType: LeadType;
  visitDate?: string;
  source?: string;
}

export interface LeadsListResponse {
  leads: Lead[];
  total: number;
  page: number;
  limit: number;
}

export interface LeadStatsResponse {
  total: number;
  byStatus: Record<string, number>;
  byType: Record<string, number>;
}

export const api = {
  createLead: (data: CreateLeadPayload) =>
    apiFetch<Lead>("/leads", { method: "POST", body: JSON.stringify(data) }),

  getLeads: (params?: { status?: string; leadType?: string; page?: number; limit?: number }) => {
    const q = new URLSearchParams();
    if (params?.status) q.set("status", params.status);
    if (params?.leadType) q.set("leadType", params.leadType);
    if (params?.page) q.set("page", String(params.page));
    if (params?.limit) q.set("limit", String(params.limit));
    return apiFetch<LeadsListResponse>(`/leads?${q}`);
  },

  getLeadStats: () => apiFetch<LeadStatsResponse>("/leads/stats"),

  updateLead: (id: number, data: { status?: LeadStatus; notes?: string }) =>
    apiFetch<Lead>(`/leads/${id}`, { method: "PATCH", body: JSON.stringify(data) }),

  login: (username: string, password: string) =>
    apiFetch<{ ok: boolean }>("/auth/login", {
      method: "POST",
      body: JSON.stringify({ username, password }),
    }),

  logout: () => apiFetch<{ ok: boolean }>("/auth/logout", { method: "POST" }),

  getMe: () => apiFetch<{ username: string }>("/auth/me"),
};
EOF

# Create flattened package.json for frontend (no workspace refs)
cat > deploy/web/package.json << 'EOF'
{
  "name": "shine-native-web",
  "version": "1.0.0",
  "type": "module",
  "private": true,
  "scripts": {
    "dev": "vite dev",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "wouter": "^3.6.0",
    "bcryptjs": "^3.0.3"
  },
  "devDependencies": {
    "@hookform/resolvers": "^3.10.0",
    "@radix-ui/react-accordion": "^1.2.12",
    "@radix-ui/react-alert-dialog": "^1.1.15",
    "@radix-ui/react-aspect-ratio": "^1.1.8",
    "@radix-ui/react-avatar": "^1.1.11",
    "@radix-ui/react-checkbox": "^1.3.3",
    "@radix-ui/react-collapsible": "^1.1.12",
    "@radix-ui/react-context-menu": "^2.2.16",
    "@radix-ui/react-dialog": "^1.1.15",
    "@radix-ui/react-dropdown-menu": "^2.1.16",
    "@radix-ui/react-hover-card": "^1.1.15",
    "@radix-ui/react-label": "^2.1.8",
    "@radix-ui/react-menubar": "^1.1.16",
    "@radix-ui/react-navigation-menu": "^1.2.14",
    "@radix-ui/react-popover": "^1.1.15",
    "@radix-ui/react-progress": "^1.1.8",
    "@radix-ui/react-radio-group": "^1.3.8",
    "@radix-ui/react-scroll-area": "^1.2.10",
    "@radix-ui/react-select": "^2.2.6",
    "@radix-ui/react-separator": "^1.1.8",
    "@radix-ui/react-slider": "^1.3.6",
    "@radix-ui/react-slot": "^1.2.4",
    "@radix-ui/react-switch": "^1.2.6",
    "@radix-ui/react-tabs": "^1.1.13",
    "@radix-ui/react-toast": "^1.2.15",
    "@radix-ui/react-toggle": "^1.1.10",
    "@radix-ui/react-toggle-group": "^1.1.11",
    "@radix-ui/react-tooltip": "^1.2.8",
    "@tailwindcss/vite": "^4.1.0",
    "@types/node": "^22.0.0",
    "@types/react": "^19.0.0",
    "@types/react-dom": "^19.0.0",
    "@vitejs/plugin-react": "^4.4.0",
    "chokidar": "^4.0.3",
    "class-variance-authority": "^0.7.1",
    "clsx": "^2.1.1",
    "cmdk": "^1.1.1",
    "date-fns": "^3.6.0",
    "embla-carousel-react": "^8.6.0",
    "fast-glob": "^3.3.3",
    "framer-motion": "^12.0.0",
    "input-otp": "^1.4.2",
    "lucide-react": "^0.460.0",
    "next-themes": "^0.4.6",
    "react": "^19.0.0",
    "react-day-picker": "^9.14.0",
    "react-dom": "^19.0.0",
    "react-hook-form": "^7.75.0",
    "react-resizable-panels": "^2.1.9",
    "recharts": "^2.15.4",
    "sonner": "^2.0.7",
    "tailwind-merge": "^3.0.0",
    "tailwindcss": "^4.1.0",
    "tailwindcss-animate": "^1.0.7",
    "tw-animate-css": "^1.4.0",
    "typescript": "^5.9.0",
    "vaul": "^1.1.2",
    "vite": "^7.3.0",
    "zod": "^3.25.0"
  }
}
EOF

# Create Vercel config
cat > deploy/web/vercel.json << 'EOF'
{
  "rewrites": [{ "source": "/(.*)", "destination": "/index.html" }]
}
EOF

# Create .env.example for frontend
cat > deploy/web/.env.example << 'EOF'
VITE_API_URL=https://your-api-url.railway.app/api
EOF

# Remove unnecessary files from web deploy
rm -f deploy/web/mockupPreviewPlugin.ts
rm -rf deploy/web/.replit-artifact

echo "[2/4] Frontend ready in deploy/web/"

# ==========================================
# BACKEND (Railway)
# ==========================================
echo "[3/4] Copying backend..."
cp -r artifacts/api-server/* deploy/api/

# Copy DB lib into backend
cp -r lib/db deploy/api/lib-db

# Copy api-zod into backend
cp -r lib/api-zod deploy/api/lib-api-zod

# Update backend imports to use local paths instead of workspace
sed -i 's|from "@workspace/db"|from "./lib-db/src/index.js"|g' deploy/api/src/routes/leads.ts
sed -i 's|from "@workspace/db"|from "./lib-db/src/index.js"|g' deploy/api/src/routes/auth.ts
sed -i 's|from "@workspace/api-zod"|from "./lib-api-zod/src/index.js"|g' deploy/api/src/routes/health.ts

# Update CORS to allow Vercel origin
cat > deploy/api/src/app.ts << 'EOF'
import express, { type Express } from "express";
import cors from "cors";
import pinoHttp from "pino-http";
import session from "express-session";
import router from "./routes";
import { logger } from "./lib/logger";

const app: Express = express();

app.use(
  pinoHttp({
    logger,
    serializers: {
      req(req) {
        return {
          id: req.id,
          method: req.method,
          url: req.url?.split("?")[0],
        };
      },
      res(res) {
        return {
          statusCode: res.statusCode,
        };
      },
    },
  }),
);

const corsOrigin = process.env.CORS_ORIGIN || "http://localhost:3000";
app.use(
  cors({
    origin: corsOrigin,
    credentials: true,
  }),
);

app.use(express.json());
app.use(express.urlencoded({ extended: true }));

const sessionSecret = process.env.SESSION_SECRET;
if (!sessionSecret) {
  throw new Error("SESSION_SECRET environment variable is required");
}

app.use(
  session({
    secret: sessionSecret,
    resave: false,
    saveUninitialized: false,
    cookie: {
      httpOnly: true,
      secure: process.env.NODE_ENV === "production",
      sameSite: process.env.NODE_ENV === "production" ? "none" : "lax",
      maxAge: 7 * 24 * 60 * 60 * 1000,
    },
  }),
);

app.use("/api", router);

export default app;
EOF

# Create backend package.json (flattened, no workspace refs)
cat > deploy/api/package.json << 'EOF'
{
  "name": "shine-native-api",
  "version": "1.0.0",
  "private": true,
  "type": "module",
  "scripts": {
    "build": "node ./build.mjs",
    "start": "node --enable-source-maps ./dist/index.mjs"
  },
  "dependencies": {
    "bcryptjs": "^3.0.3",
    "cookie-parser": "^1.4.7",
    "cors": "^2.8.6",
    "drizzle-orm": "^0.43.0",
    "drizzle-zod": "^0.8.3",
    "express": "^5.2.1",
    "express-session": "^1.19.0",
    "pg": "^8.20.0",
    "pino": "^9.14.0",
    "pino-http": "^10.5.0",
    "zod": "^3.25.0"
  },
  "devDependencies": {
    "@types/cookie-parser": "^1.4.10",
    "@types/cors": "^2.8.19",
    "@types/express": "^5.0.6",
    "@types/express-session": "^1.19.0",
    "@types/node": "^22.0.0",
    "@types/pg": "^8.20.0",
    "esbuild": "0.27.3",
    "esbuild-plugin-pino": "^2.3.3",
    "pino-pretty": "^13.1.3",
    "thread-stream": "3.1.0",
    "typescript": "^5.9.0"
  }
}
EOF

# Remove workspace tsconfig refs
cat > deploy/api/tsconfig.json << 'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "esModuleInterop": true,
    "strict": true,
    "skipLibCheck": true,
    "outDir": "./dist",
    "declaration": true,
    "declarationMap": true
  },
  "include": ["src/**/*", "lib-db/src/**/*", "lib-api-zod/src/**/*"]
}
EOF

# Add .env.example for backend
cat > deploy/api/.env.example << 'EOF'
DATABASE_URL=postgresql://username:password@host:5432/dbname
SESSION_SECRET=your-random-secret-here
PORT=8080
NODE_ENV=production
CORS_ORIGIN=https://your-frontend-url.vercel.app
EOF

# Add a Railway-specific start script
cat > deploy/api/Procfile << 'EOF'
web: npm run build && npm start
EOF

rm -rf deploy/api/.replit-artifact

echo "[4/4] Backend ready in deploy/api/"

echo ""
echo "=========================================="
echo "DEPLOY FOLDERS CREATED!"
echo "=========================================="
echo ""
echo "Next steps:"
echo ""
echo "1. FRONTEND (Vercel):"
echo "   cd deploy/web"
echo "   git init"
echo "   git add ."
echo "   git commit -m ' Shine Native frontend'"
echo "   gh repo create shinenative-web --public --source=. --push"
echo "   # Then go to vercel.com, import shinenative-web"
echo "   # Add env var: VITE_API_URL=https://your-api.railway.app/api"
echo ""
echo "2. BACKEND (Railway):"
echo "   cd deploy/api"
echo "   git init"
echo "   git add ."
echo "   git commit -m ' Shine Native API'"
echo "   gh repo create shinenative-api --public --source=. --push"
echo "   # Then go to railway.app, import shinenative-api"
echo "   # Add Postgres database"
echo "   # Add env vars: DATABASE_URL, SESSION_SECRET, CORS_ORIGIN"
echo ""
echo "3. Run DB seed on Railway:"
echo "   # After deploy, go to Railway dashboard -> your service -> Shell"
echo "   # Run: npx drizzle-kit push --config lib-db/drizzle.config.ts"
echo "   # Then run seed: node -e \"require('bcryptjs'); console.log('seed script needed')\""
echo ""
