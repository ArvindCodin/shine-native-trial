import type { Request, Response, NextFunction } from "express";

export function requireAuth(req: Request, res: Response, next: NextFunction): void {
  const session = (req as Request & { session?: { adminUsername?: string } }).session;
  if (!session?.adminUsername) {
    res.status(401).json({ error: "Unauthorized" });
    return;
  }
  next();
}
