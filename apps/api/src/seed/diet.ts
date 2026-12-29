import { and, eq, isNull, sql } from "drizzle-orm";
import { v7 as uuidv7 } from "uuid";
import { z } from "zod";
import type { Db } from "../db/client.js";
import { meal } from "../db/schema.js";

/** apps/api/seed/diet.json: the athlete's meals in the order of the day. */
export const DietFileSchema = z.object({
  meals: z
    .array(
      z.object({
        name: z.string().trim().min(1),
        /** A free meal can take its place (lunch and dinner). */
        allowsFree: z.boolean().default(false),
        items: z.array(z.object({ name: z.string().min(1), amount: z.string().min(1) })),
        kcal: z.number().int().nonnegative(),
        proteinG: z.number().int().nonnegative(),
        carbG: z.number().int().nonnegative(),
        fatG: z.number().int().nonnegative(),
      }),
    )
    .refine((meals) => new Set(meals.map((m) => m.name)).size === meals.length, {
      message: "Meal names must be unique",
    }),
});
export type DietFile = z.infer<typeof DietFileSchema>;

/** What the file says about a meal, in the file's key order, to compare a row with its seed. */
const fields = (row: typeof meal.$inferSelect) => ({
  name: row.name,
  allowsFree: row.allowsFree,
  items: row.items.map((item) => ({ name: item.name, amount: item.amount })),
  kcal: row.kcal,
  proteinG: row.proteinG,
  carbG: row.carbG,
  fatG: row.fatG,
  position: row.position,
});

/**
 * Makes the athlete's live meals equal to the file (docs/decisions/0049), matching by name: a new name is added, a
 * known one is updated when something changed, and a live meal that left the file is soft-deleted (its checks stay
 * and keep counting for the days already done). Every write stamps server_updated_at, the pull cursor, so devices
 * that already synced receive it.
 */
export async function importDiet(
  db: Db,
  athleteId: string,
  diet: DietFile,
): Promise<{ added: number; updated: number; removed: number }> {
  return db.transaction(async (tx) => {
    const now = new Date();
    const stamp = { updatedAt: now, serverUpdatedAt: sql`date_trunc('milliseconds', now())` };
    const live = await tx
      .select()
      .from(meal)
      .where(and(eq(meal.athleteId, athleteId), isNull(meal.deletedAt)));
    const counts = { added: 0, updated: 0, removed: 0 };
    for (const [position, seed] of diet.meals.entries()) {
      const values = { ...seed, position };
      const existing = live.find((row) => row.name === seed.name);
      if (!existing) {
        await tx
          .insert(meal)
          .values({ id: uuidv7(), athleteId, ...values, createdAt: now, updatedAt: now });
        counts.added++;
      } else if (JSON.stringify(values) !== JSON.stringify(fields(existing))) {
        await tx
          .update(meal)
          .set({ ...values, ...stamp })
          .where(eq(meal.id, existing.id));
        counts.updated++;
      }
    }
    const names = new Set(diet.meals.map((m) => m.name));
    for (const row of live.filter((row) => !names.has(row.name))) {
      await tx
        .update(meal)
        .set({ deletedAt: now, ...stamp })
        .where(eq(meal.id, row.id));
      counts.removed++;
    }
    return counts;
  });
}
