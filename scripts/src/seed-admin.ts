import bcrypt from "bcryptjs";
import { db, adminTable } from "@workspace/db";
import { eq } from "drizzle-orm";

const username = process.env.ADMIN_USERNAME ?? "admin";
const password = process.env.ADMIN_PASSWORD ?? "shinenative2026";

async function seedAdmin() {
  const [existing] = await db.select().from(adminTable).where(eq(adminTable.username, username));
  if (existing) {
    console.log(`Admin '${username}' already exists.`);
    process.exit(0);
  }
  const passwordHash = await bcrypt.hash(password, 10);
  await db.insert(adminTable).values({ username, passwordHash });
  console.log(`Admin '${username}' created successfully.`);
  process.exit(0);
}

seedAdmin().catch((err) => {
  console.error("Failed to seed admin:", err);
  process.exit(1);
});
