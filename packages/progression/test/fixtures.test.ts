import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import {
  type ActivityXp,
  type Attribute,
  type AttributeSet,
  type AttributeXp,
  activityXp,
  athleteLevel,
  attributeLevels,
  type DietDay,
  type DietXp,
  dietFreeMealsLeft,
  dietXp,
  type HabitCheckDay,
  type HabitStreak,
  type HabitXp,
  type HistoryActivity,
  type HistorySession,
  habitStreak,
  habitXp,
  isActivityLinked,
  type JiuJitsuXp,
  jiuJitsuXp,
  levelForXp,
  type PauseInterval,
  type ProgressHistory,
  progressHistory,
  rankForLevel,
  type SessionXpInput,
  type Streak,
  type StreakSession,
  streak,
  type TitleSession,
  titles,
  type UnlockedTitle,
  xpForSession,
} from "../src/index.js";

interface Fixture<I, E> {
  function: string;
  cases: { name: string; input: I; expected: E }[];
}

function load<I, E>(file: string): Fixture<I, E> {
  const url = new URL(`../../fixtures/${file}`, import.meta.url);
  return JSON.parse(readFileSync(url, "utf8")) as Fixture<I, E>;
}

describe("levelForXp", () => {
  const fixture = load<{ xp: number }, { level: number }>("level-for-xp.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(levelForXp(input.xp)).toBe(expected.level);
  });
});

describe("athleteLevel", () => {
  const fixture = load<{ xp: number }, ReturnType<typeof athleteLevel>>("athlete-level.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(athleteLevel(input.xp)).toEqual(expected);
  });
});

describe("rankForLevel", () => {
  const fixture = load<{ level: number }, { id: string }>("rank-for-level.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect({ id: rankForLevel(input.level).id }).toEqual(expected);
  });
});

describe("xpForSession", () => {
  const fixture = load<SessionXpInput, ReturnType<typeof xpForSession>>("xp-for-session.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(xpForSession(input)).toEqual(expected);
  });
});

describe("progressHistory", () => {
  const fixture = load<
    { sessions: HistorySession[]; activities?: HistoryActivity[]; extraXp?: number },
    ProgressHistory
  >("progress-history.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(
      progressHistory(input.sessions, input.activities, undefined, input.extraXp ?? 0),
    ).toEqual(expected);
  });
});

describe("streak", () => {
  const fixture = load<
    { today: string; sessions: StreakSession[]; pauses?: PauseInterval[] },
    Streak
  >("streak.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(streak(input.sessions, input.today, input.pauses ?? [])).toEqual(expected);
  });
});

describe("titles", () => {
  const fixture = load<
    { sessions: TitleSession[]; pauses?: PauseInterval[] },
    { titles: UnlockedTitle[] }
  >("titles.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(titles(input.sessions, input.pauses ?? [])).toEqual(expected.titles);
  });
});

describe("attributeLevels", () => {
  const fixture = load<
    { sets: AttributeSet[]; extra?: Partial<AttributeXp>[] },
    Record<Attribute, { xp: number; level: number }>
  >("attribute-levels.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(attributeLevels(input.sets, input.extra)).toEqual(expected);
  });
});

describe("activityXp", () => {
  const fixture = load<{ activityType: string; durationSeconds: number }, ActivityXp>(
    "activity-xp.json",
  );
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(activityXp(input)).toEqual(expected);
  });
});

describe("isActivityLinked", () => {
  const fixture = load<
    {
      activity: { startedAt: string; durationSeconds: number };
      sessions: { startedAt: string; finishedAt: string }[];
    },
    { linked: boolean }
  >("activity-link.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(isActivityLinked(input.activity, input.sessions)).toBe(expected.linked);
  });
});

describe("habitXp", () => {
  const fixture = load<{ checks: HabitCheckDay[] }, HabitXp>("habit-xp.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(habitXp(input.checks)).toEqual(expected);
  });
});

describe("habitStreak", () => {
  const fixture = load<{ dates: string[]; today: string }, HabitStreak>("habit-streak.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(habitStreak(input.dates, input.today)).toEqual(expected);
  });
});

describe("dietXp", () => {
  const fixture = load<{ days: DietDay[] }, DietXp>("diet-xp.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(dietXp(input.days)).toEqual(expected);
  });
});

describe("dietFreeMealsLeft", () => {
  const fixture = load<{ freeDates: string[]; day: string }, number>("diet-free-meals.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(dietFreeMealsLeft(input.freeDates, input.day)).toEqual(expected);
  });
});

describe("jiuJitsuXp", () => {
  const fixture = load<{ minutes: number }, JiuJitsuXp>("jiu-jitsu-xp.json");
  it.each(fixture.cases)("$name", ({ input, expected }) => {
    expect(jiuJitsuXp(input.minutes)).toEqual(expected);
  });
});
