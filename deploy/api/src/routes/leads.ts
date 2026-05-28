import { Router, type IRouter } from "express";
import { db, leadsTable, insertLeadSchema, updateLeadSchema } from "../../lib-db/src/index.js";
import { eq, desc, and, count, SQL } from "drizzle-orm";
import { requireAuth } from "../middleware/auth";

const router: IRouter = Router();

router.post("/leads", async (req, res) => {
  const parsed = insertLeadSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "Validation failed", details: parsed.error.issues });
    return;
  }
  try {
    const [lead] = await db.insert(leadsTable).values(parsed.data).returning();
    res.status(201).json(lead);
  } catch (err) {
    req.log.error({ err }, "Failed to create lead");
    res.status(500).json({ error: "Internal server error" });
  }
});

router.get("/leads", requireAuth, async (req, res) => {
  const { status, leadType, page = "1", limit = "20" } = req.query as Record<string, string>;
  const pageNum = Math.max(1, parseInt(page));
  const limitNum = Math.min(100, Math.max(1, parseInt(limit)));
  const offset = (pageNum - 1) * limitNum;

  const conditions: SQL[] = [];
  if (status) conditions.push(eq(leadsTable.status, status as Parameters<typeof eq>[1]));
  if (leadType) conditions.push(eq(leadsTable.leadType, leadType as Parameters<typeof eq>[1]));

  const where = conditions.length > 0 ? and(...conditions) : undefined;

  try {
    const [leads, [{ total }]] = await Promise.all([
      db.select().from(leadsTable).where(where).orderBy(desc(leadsTable.createdAt)).limit(limitNum).offset(offset),
      db.select({ total: count() }).from(leadsTable).where(where),
    ]);
    res.json({ leads, total: Number(total), page: pageNum, limit: limitNum });
  } catch (err) {
    req.log.error({ err }, "Failed to fetch leads");
    res.status(500).json({ error: "Internal server error" });
  }
});

router.get("/leads/stats", requireAuth, async (req, res) => {
  try {
    const allLeads = await db.select().from(leadsTable);
    const stats = {
      total: allLeads.length,
      byStatus: {} as Record<string, number>,
      byType: {} as Record<string, number>,
    };
    for (const lead of allLeads) {
      stats.byStatus[lead.status] = (stats.byStatus[lead.status] || 0) + 1;
      stats.byType[lead.leadType] = (stats.byType[lead.leadType] || 0) + 1;
    }
    res.json(stats);
  } catch (err) {
    req.log.error({ err }, "Failed to fetch lead stats");
    res.status(500).json({ error: "Internal server error" });
  }
});

router.patch("/leads/:id", requireAuth, async (req, res) => {
  const id = parseInt(req.params.id);
  if (isNaN(id)) {
    res.status(400).json({ error: "Invalid id" });
    return;
  }
  const parsed = updateLeadSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "Validation failed" });
    return;
  }
  try {
    const [lead] = await db
      .update(leadsTable)
      .set({ ...parsed.data, updatedAt: new Date() })
      .where(eq(leadsTable.id, id))
      .returning();
    if (!lead) {
      res.status(404).json({ error: "Lead not found" });
      return;
    }
    res.json(lead);
  } catch (err) {
    req.log.error({ err }, "Failed to update lead");
    res.status(500).json({ error: "Internal server error" });
  }
});

export default router;
