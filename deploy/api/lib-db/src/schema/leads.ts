import { pgTable, serial, text, timestamp, pgEnum } from "drizzle-orm/pg-core";
import { createInsertSchema, createSelectSchema } from "drizzle-zod";
import { z } from "zod/v4";

export const leadTypeEnum = pgEnum("lead_type", [
  "enquiry",
  "book_visit",
  "nri_desk",
  "brochure_download",
]);

export const leadStatusEnum = pgEnum("lead_status", [
  "new",
  "contacted",
  "in_progress",
  "converted",
  "not_interested",
]);

export const leadsTable = pgTable("leads", {
  id: serial("id").primaryKey(),
  name: text("name").notNull(),
  email: text("email"),
  phone: text("phone").notNull(),
  message: text("message"),
  projectName: text("project_name"),
  projectId: text("project_id"),
  leadType: leadTypeEnum("lead_type").notNull().default("enquiry"),
  status: leadStatusEnum("status").notNull().default("new"),
  notes: text("notes"),
  visitDate: text("visit_date"),
  source: text("source"),
  createdAt: timestamp("created_at").defaultNow().notNull(),
  updatedAt: timestamp("updated_at").defaultNow().notNull(),
});

export const insertLeadSchema = createInsertSchema(leadsTable).omit({
  id: true,
  createdAt: true,
  updatedAt: true,
});

export const updateLeadSchema = z.object({
  status: z.enum(["new", "contacted", "in_progress", "converted", "not_interested"]).optional(),
  notes: z.string().optional(),
});

export const selectLeadSchema = createSelectSchema(leadsTable);

export type InsertLead = z.infer<typeof insertLeadSchema>;
export type UpdateLead = z.infer<typeof updateLeadSchema>;
export type Lead = typeof leadsTable.$inferSelect;
