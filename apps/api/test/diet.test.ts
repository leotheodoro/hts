import { asc, eq, inArray } from "drizzle-orm";
import { afterAll, describe, expect, it } from "vitest";
import { athlete, meal } from "../src/db/schema.js";
import { DietFileSchema, importDiet } from "../src/seed/diet.js";
import { createTestAccount, createTestDb, removeAccounts } from "./db.js";

const { db, close } = createTestDb();
const athletes: string[] = [];

afterAll(async () => {
  await removeAccounts(db, athletes);
  if (athletes.length > 0) {
    await db.delete(meal).where(inArray(meal.athleteId, athletes));
    await db.delete(athlete).where(inArray(athlete.id, athletes));
  }
  await close();
});

const macros = { kcal: 705, proteinG: 51, carbG: 78, fatG: 20 };
const diet = DietFileSchema.parse({
  meals: [
    { name: "Café da manhã", items: [{ name: "Ovos", amount: "4 un." }], ...macros, kcal: 650 },
    { name: "Almoço", allowsFree: true, items: [{ name: "Arroz", amount: "225 g" }], ...macros },
  ],
});

const meals = (athleteId: string) =>
  db.select().from(meal).where(eq(meal.athleteId, athleteId)).orderBy(asc(meal.position));

describe("importDiet", () => {
  it("adds the meals in the order of the file and is idempotent", async () => {
    const leo = await createTestAccount(db);
    athletes.push(leo.athleteId);
    expect(await importDiet(db, leo.athleteId, diet)).toEqual({ added: 2, updated: 0, removed: 0 });
    expect(await importDiet(db, leo.athleteId, diet)).toEqual({ added: 0, updated: 0, removed: 0 });
    const rows = await meals(leo.athleteId);
    expect(rows.map((row) => [row.name, row.position, row.allowsFree, row.kcal])).toEqual([
      ["Café da manhã", 0, false, 650],
      ["Almoço", 1, true, 705],
    ]);
    expect(rows[0]?.items).toEqual([{ name: "Ovos", amount: "4 un." }]);
  });

  it("updates a changed meal, removes one that left the file and stamps the pull cursor", async () => {
    const leo = await createTestAccount(db);
    athletes.push(leo.athleteId);
    await importDiet(db, leo.athleteId, diet);
    const [before] = await meals(leo.athleteId);
    const changed = DietFileSchema.parse({
      meals: [
        { name: "Café da manhã", items: [{ name: "Ovos", amount: "5 un." }], ...macros, kcal: 700 },
        { name: "Janta", allowsFree: true, items: [], ...macros },
      ],
    });
    expect(await importDiet(db, leo.athleteId, changed)).toEqual({
      added: 1,
      updated: 1,
      removed: 1,
    });
    const rows = await meals(leo.athleteId);
    const live = rows.filter((row) => row.deletedAt === null);
    expect(live.map((row) => [row.name, row.position, row.kcal])).toEqual([
      ["Café da manhã", 0, 700],
      ["Janta", 1, 705],
    ]);
    const breakfast = live[0];
    expect(breakfast?.id).toBe(before?.id);
    expect(breakfast?.items).toEqual([{ name: "Ovos", amount: "5 un." }]);
    expect(breakfast?.serverUpdatedAt.getTime()).toBeGreaterThanOrEqual(
      before?.serverUpdatedAt.getTime() ?? 0,
    );
    const lunch = rows.find((row) => row.name === "Almoço");
    expect(lunch?.deletedAt).not.toBeNull();
  });

  it("refuses two meals with the same name", () => {
    expect(() =>
      DietFileSchema.parse({
        meals: [
          { name: "Almoço", items: [], ...macros },
          { name: "Almoço", items: [], ...macros },
        ],
      }),
    ).toThrow();
  });
});
