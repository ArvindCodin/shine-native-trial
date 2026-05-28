import { Router, type IRouter } from "express";
import bcrypt from "bcryptjs";
import { db, adminTable } from "../../lib-db/src/index.js";
import { eq } from "drizzle-orm";
import type { Request } from "express";

interface SessionRequest extends Request {
  session: Request["session"] & { adminUsername?: string };
}

const router: IRouter = Router();

router.post("/auth/login", async (req: SessionRequest, res) => {
  const { username, password } = req.body as { username?: string; password?: string };
  if (!username || !password) {
    res.status(400).json({ error: "Username and password required" });
    return;
  }
  try {
    const [admin] = await db.select().from(adminTable).where(eq(adminTable.username, username));
    if (!admin) {
      res.status(401).json({ error: "Invalid credentials" });
      return;
    }
    const valid = await bcrypt.compare(password, admin.passwordHash);
    if (!valid) {
      res.status(401).json({ error: "Invalid credentials" });
      return;
    }
    req.session.adminUsername = admin.username;
    res.json({ ok: true });
  } catch (err) {
    req.log.error({ err }, "Login error");
    res.status(500).json({ error: "Internal server error" });
  }
});

router.post("/auth/logout", (req: SessionRequest, res) => {
  req.session.destroy(() => {
    res.json({ ok: true });
  });
});

router.get("/auth/me", (req: SessionRequest, res) => {
  if (!req.session.adminUsername) {
    res.status(401).json({ error: "Not authenticated" });
    return;
  }
  res.json({ username: req.session.adminUsername });
});

export default router;
