import rulesJson from "../progression.json" with { type: "json" };

export type RankId = "E" | "D" | "C" | "B" | "A" | "S";

export interface Rank {
  id: RankId;
  minLevel: number;
}

export interface ProgressionRules {
  xp: {
    setCompleted: number;
    sessionCompleted: number;
    personalRecord: number;
    volume: { kgPerXp: number; maxXp: number };
  };
  level: { base: number; exponent: number };
  activity: {
    xpPerMinute: number;
    maxMinutes: number;
    attributeXp: number;
    minutesPerAttributeXp: number;
    /** Garmin activity type (upper case) → stimuli it counts as; unknown types feed no attribute. */
    stimuli: Record<string, Stimulus[]>;
  };
  habit: {
    cycleDays: number;
    vitalityXp: number;
    athleteXp: number;
    multiplierFromDay: number;
    multiplier: number;
    maxActive: number;
  };
  jiuJitsu: {
    blockMinutes: number;
    maxMinutes: number;
    athleteXp: number;
    /** Attribute XP of one block of `blockMinutes`. */
    attributes: Partial<AttributeXp>;
  };
  diet: {
    fullDayXp: number;
    almostDayXp: number;
    perfectWeekXp: number;
    freeMealsPerWeek: number;
  };
  /** XP one completed set gives to each attribute, by stimulus of its block (docs/decisions/0046). */
  attributes: { stimulus: Record<Stimulus, Partial<AttributeXp>> };
  ranks: Rank[];
}

export const rules = rulesJson as ProgressionRules;

/** Cumulative XP at which level `level` ends (and level + 1 starts). */
export function xpToCompleteLevel(level: number, r: ProgressionRules = rules): number {
  return Math.round(r.level.base * level ** r.level.exponent);
}

export function levelForXp(xp: number, r: ProgressionRules = rules): number {
  let level = 1;
  while (xp >= xpToCompleteLevel(level, r)) level += 1;
  return level;
}

export function rankForLevel(level: number, r: ProgressionRules = rules): Rank {
  let current = r.ranks[0];
  for (const rank of r.ranks) {
    if (level >= rank.minLevel) current = rank;
  }
  if (!current) throw new Error("progression.json has no ranks");
  return current;
}

/** The athlete's level and rank from total XP. S is the top rank; the level has no cap (docs/decisions/0045). */
export function athleteLevel(
  xp: number,
  r: ProgressionRules = rules,
): { level: number; rank: RankId } {
  const level = levelForXp(xp, r);
  return { level, rank: rankForLevel(level, r).id };
}

export interface SessionXpInput {
  completedSets: number;
  personalRecords: number;
  /** Sum of kg × reps over completed sets. */
  volumeKg: number;
}

export interface SessionXp {
  sets: number;
  session: number;
  records: number;
  volume: number;
  total: number;
}

/** XP earned by one completed session. */
export function xpForSession(input: SessionXpInput, r: ProgressionRules = rules): SessionXp {
  const sets = input.completedSets * r.xp.setCompleted;
  const session = r.xp.sessionCompleted;
  const records = input.personalRecords * r.xp.personalRecord;
  const volume = Math.min(Math.floor(input.volumeKg / r.xp.volume.kgPerXp), r.xp.volume.maxXp);
  return { sets, session, records, volume, total: sets + session + records + volume };
}

export interface HistorySet {
  exerciseId: string;
  unit: "reps" | "seconds" | "minutes" | "meters" | "calories";
  completed: boolean;
  /** Decimal string ("62.5"), or null. */
  weightKg: string | null;
  reps: number | null;
}

export interface SessionProgress {
  completedSets: number;
  /** Decimal string, exact. */
  volumeKg: string;
  /** Exercises whose best load beat every earlier session, in first-seen order. */
  records: string[];
  xp: number;
}

export interface ProgressHistory {
  sessions: SessionProgress[];
  totalXp: number;
  level: number;
  rank: RankId;
}

// Loads are exact decimals: work in hundredths of a kg (numeric(6,2) in Postgres) to avoid float error.
const toCents = (kg: string): bigint => {
  const [whole = "0", fraction = ""] = kg.split(".");
  return BigInt(whole) * 100n + BigInt(fraction.padEnd(2, "0").slice(0, 2));
};

const centsToString = (cents: bigint): string => {
  const whole = cents / 100n;
  const fraction = cents % 100n;
  if (fraction === 0n) return whole.toString();
  return `${whole}.${fraction.toString().padStart(2, "0").replace(/0$/, "")}`;
};

/** A fight round block: complete rounds and the load of each exercise (decimal strings). */
export interface HistoryRound {
  roundsCompleted: number;
  weightsKg: string[];
}

export interface HistorySession {
  sets: HistorySet[];
  rounds?: HistoryRound[];
}

/** An imported activity (Garmin). Linked ones overlap an HTS workout and give no XP of their own. */
export interface HistoryActivity {
  activityType: string;
  durationSeconds: number;
  linked: boolean;
}

/**
 * Derived progress of completed sessions in chronological order (docs/decisions/0010, 0019, 0027).
 * Volume is kg × reps of completed rep sets plus kg × rounds of fight rounds. Each complete round
 * counts as a completed set. A record is a load above every earlier session for that exercise
 * (sets only); the first time an exercise is logged sets the bar and is not a record.
 */
export function progressHistory(
  sessions: HistorySession[],
  activities: HistoryActivity[] = [],
  r: ProgressionRules = rules,
  extraXp = 0,
): ProgressHistory {
  const best = new Map<string, bigint>();
  const result: SessionProgress[] = [];
  let totalXp = 0;
  for (const session of sessions) {
    const done = session.sets.filter((s) => s.completed);
    let volumeCents = 0n;
    const sessionBest = new Map<string, bigint>();
    for (const set of done) {
      if (set.weightKg === null) continue;
      const cents = toCents(set.weightKg);
      if (set.unit === "reps" && set.reps !== null) volumeCents += cents * BigInt(set.reps);
      const current = sessionBest.get(set.exerciseId);
      if (current === undefined || cents > current) sessionBest.set(set.exerciseId, cents);
    }
    let roundSets = 0;
    for (const round of session.rounds ?? []) {
      roundSets += round.roundsCompleted;
      for (const kg of round.weightsKg) volumeCents += toCents(kg) * BigInt(round.roundsCompleted);
    }
    const records: string[] = [];
    for (const [exerciseId, cents] of sessionBest) {
      const previous = best.get(exerciseId);
      if (previous !== undefined && cents > previous) records.push(exerciseId);
      if (previous === undefined || cents > previous) best.set(exerciseId, cents);
    }
    const volumeKg = centsToString(volumeCents);
    const completedSets = done.length + roundSets;
    const xp = xpForSession(
      { completedSets, personalRecords: records.length, volumeKg: Number(volumeKg) },
      r,
    ).total;
    totalXp += xp;
    result.push({ completedSets, volumeKg, records, xp });
  }
  for (const activity of activities) {
    if (!activity.linked) totalXp += activityXp(activity, r).xp;
  }
  totalXp += extraXp;
  return { sessions: result, totalXp, ...athleteLevel(totalXp, r) };
}

export interface StreakSession {
  /** Athlete's calendar day, "YYYY-MM-DD". */
  localDate: string;
  /** Sessions per week of the session's arc; null for filler (Manutenção) arcs. */
  weeklyGoal: number | null;
}

export interface Streak {
  /** Consecutive weeks with the goal met, up to now. The week in progress only adds once met. */
  current: number;
  best: number;
  thisWeek: { done: number; goal: number };
}

const DAY_MS = 86_400_000;
const dayNumber = (date: string) => Date.parse(`${date}T00:00:00Z`) / DAY_MS;
/** Monday of the week, as a day number (1970-01-05 was a Monday). */
const weekStart = (day: number) => day - ((((day - 4) % 7) + 7) % 7);

/** A pause of an arc (docs/decisions/0038): it covers startDate up to the day before endDate; open (null) up to today. */
export interface PauseInterval {
  startDate: string;
  endDate: string | null;
}

/** Mondays (day numbers) of the weeks with at least one day covered by a pause, up to `lastDay`. */
function pausedWeeks(pauses: PauseInterval[], lastDay: number): Set<number> {
  const weeks = new Set<number>();
  for (const pause of pauses) {
    const end = pause.endDate === null ? lastDay + 1 : dayNumber(pause.endDate);
    const start = dayNumber(pause.startDate);
    if (end <= start) continue;
    for (let week = weekStart(start); week < end; week += 7) weeks.add(week);
  }
  return weeks;
}

/**
 * Weekly streak (docs/decisions/0020): weeks run Monday to Sunday; the goal is the weekly goal of the
 * week's arc. Filler sessions only give XP and are left out (docs/decisions/0030); a week with no
 * sessions uses the last known goal.
 */
export function streak(
  sessions: StreakSession[],
  today: string,
  pauses: PauseInterval[] = [],
): Streak {
  const paused = pausedWeeks(pauses, dayNumber(today));
  const weeks = new Map<number, { done: number; goal: number | null }>();
  for (const s of sessions) {
    if (s.weeklyGoal === null) continue;
    const week = weekStart(dayNumber(s.localDate));
    const entry = weeks.get(week) ?? { done: 0, goal: null };
    entry.done += 1;
    entry.goal = Math.max(entry.goal ?? 0, s.weeklyGoal);
    weeks.set(week, entry);
  }
  const current = weekStart(dayNumber(today));
  const first = Math.min(...weeks.keys(), current);
  let lastGoal = 0;
  let run = 0;
  let best = 0;
  let streakBeforeCurrent = 0;
  let thisWeek = { done: 0, goal: 0 };
  for (let week = first; week <= current; week += 7) {
    const entry = weeks.get(week);
    if (entry?.goal != null) lastGoal = entry.goal;
    const goal = entry?.goal ?? lastGoal;
    const done = entry?.done ?? 0;
    const met = done > 0 && done >= goal;
    if (week === current) {
      streakBeforeCurrent = run;
      thisWeek = { done, goal };
      if (met) run += 1;
    } else {
      // A paused week left without the goal neither breaks nor adds (docs/decisions/0038).
      run = met ? run + 1 : paused.has(week) ? run : 0;
    }
    best = Math.max(best, run);
  }
  const met = thisWeek.done > 0 && thisWeek.done >= thisWeek.goal;
  return { current: met ? streakBeforeCurrent + 1 : streakBeforeCurrent, best, thisWeek };
}

export type TitleId =
  | "first-session"
  | "recruitment-complete"
  | "perfect-week"
  | "streak-lit"
  | "limit-broken-10"
  | "hundred-bars"
  | "ready-for-battle";

/** What a completed session contributes to the titles, in chronological order. */
export interface TitleSession {
  localDate: string;
  /** null for filler (Manutenção) sessions. */
  weeklyGoal: number | null;
  /** Limits broken in this session. */
  records: number;
  /** Completed sets of "barra fixa" (pull-ups). */
  pullUpSets: number;
  /** "first" when it closed the athlete's first arc, "special" when it closed a special arc (Véspera). */
  completedArc: "first" | "special" | null;
}

export interface UnlockedTitle {
  id: TitleId;
  unlockedOn: string;
}

/**
 * Fixed title catalog (docs/decisions/0021). Unlocks are derived from the sessions, in unlock order;
 * titles unlocked by the same session keep the order of the checks below. Filler sessions count for
 * records and pull-ups but not for the week (docs/decisions/0030).
 */
export function titles(sessions: TitleSession[], pauses: PauseInterval[] = []): UnlockedTitle[] {
  const last = sessions.at(-1);
  const paused = pausedWeeks(pauses, last ? dayNumber(last.localDate) : 0);
  /** Every week from `from` to `to` (exclusive) was paused, so the run carries over them. */
  const allPaused = (from: number, to: number) => {
    for (let w = from; w < to; w += 7) if (!paused.has(w)) return false;
    return true;
  };
  const unlocked: UnlockedTitle[] = [];
  const has = new Set<TitleId>();
  const unlock = (id: TitleId, date: string) => {
    if (has.has(id)) return;
    has.add(id);
    unlocked.push({ id, unlockedOn: date });
  };
  let records = 0;
  let pullUps = 0;
  let week: number | null = null;
  let done = 0;
  let goal = 0;
  let met = false;
  let runBefore = 0;
  for (const s of sessions) {
    records += s.records;
    pullUps += s.pullUpSets;
    unlock("first-session", s.localDate);
    if (s.completedArc === "first") unlock("recruitment-complete", s.localDate);
    if (records >= 10) unlock("limit-broken-10", s.localDate);
    if (s.weeklyGoal !== null) {
      const w = weekStart(dayNumber(s.localDate));
      if (w !== week) {
        if (week !== null) {
          const run = met ? runBefore + 1 : paused.has(week) ? runBefore : 0;
          runBefore = allPaused(week + 7, w) ? run : 0;
        }
        week = w;
        done = 0;
        goal = 0;
        met = false;
      }
      done += 1;
      goal = Math.max(goal, s.weeklyGoal);
      if (!met && done >= goal) {
        met = true;
        unlock("perfect-week", s.localDate);
        if (runBefore + 1 >= 4) unlock("streak-lit", s.localDate);
      }
    }
    if (pullUps >= 100) unlock("hundred-bars", s.localDate);
    if (s.completedArc === "special") unlock("ready-for-battle", s.localDate);
  }
  return unlocked;
}

/** What a block stores (Postgres enum `attribute`, column `block.attributes`): the kind of work its sets are. */
export const STIMULI = ["strength", "power", "conditioning", "core", "mobility"] as const;
export type Stimulus = (typeof STIMULI)[number];

/** The athlete's attributes: FOR, AGI, PER, VIT, INT. Derived, never stored (docs/decisions/0046). */
export const ATTRIBUTES = [
  "strength",
  "agility",
  "perception",
  "vitality",
  "intelligence",
] as const;
export type Attribute = (typeof ATTRIBUTES)[number];
/** Always the five keys; 0 when nothing. */
export type AttributeXp = Record<Attribute, number>;

const noAttributeXp = (): AttributeXp =>
  Object.fromEntries(ATTRIBUTES.map((a) => [a, 0])) as AttributeXp;

/** Attribute XP of one completed set of these stimuli: per attribute, the largest weight, never the sum. */
export function stimulusWeights(stimuli: Stimulus[], r: ProgressionRules = rules): AttributeXp {
  const weights = noAttributeXp();
  for (const stimulus of stimuli) {
    for (const attribute of ATTRIBUTES) {
      weights[attribute] = Math.max(
        weights[attribute],
        r.attributes.stimulus[stimulus]?.[attribute] ?? 0,
      );
    }
  }
  return weights;
}

export interface AttributeSet {
  /** Stimuli of the set's block. A complete fight round is one completed set. */
  stimuli: Stimulus[];
  completed: boolean;
}

/**
 * Each attribute has its own level on the athlete's curve, without a cap (docs/decisions/0023): every
 * completed set gives the weights of its block's stimuli; `extra` adds what activities, jiu-jitsu logs and
 * habit cycles give.
 */
export function attributeLevels(
  sets: AttributeSet[],
  extra: Partial<AttributeXp>[] = [],
  r: ProgressionRules = rules,
): Record<Attribute, { xp: number; level: number }> {
  const xp = noAttributeXp();
  for (const set of sets) {
    if (!set.completed) continue;
    const weights = stimulusWeights(set.stimuli, r);
    for (const attribute of ATTRIBUTES) xp[attribute] += weights[attribute];
  }
  for (const entry of extra) {
    for (const attribute of ATTRIBUTES) xp[attribute] += entry[attribute] ?? 0;
  }
  return Object.fromEntries(
    ATTRIBUTES.map((a) => [a, { xp: xp[a], level: levelForXp(xp[a], r) }]),
  ) as Record<Attribute, { xp: number; level: number }>;
}

export interface ActivityXp {
  /** Whole minutes that count, up to the cap. */
  minutes: number;
  xp: number;
  /** What each attribute gets. */
  attributes: AttributeXp;
}

/**
 * XP of an imported activity (Garmin): only time counts, up to `maxMinutes`. The attribute base is
 * `attributeXp` every `minutesPerAttributeXp` minutes, rounded half up; each attribute gets
 * floor((base × weight + 5) / 10) with the weights of the type's stimuli.
 */
export function activityXp(
  activity: { activityType: string; durationSeconds: number },
  r: ProgressionRules = rules,
): ActivityXp {
  const a = r.activity;
  const minutes = Math.min(Math.floor(Math.max(activity.durationSeconds, 0) / 60), a.maxMinutes);
  const base = Math.round((minutes * a.attributeXp) / a.minutesPerAttributeXp);
  const weights = stimulusWeights(a.stimuli[activity.activityType] ?? [], r);
  return {
    minutes,
    xp: minutes * a.xpPerMinute,
    attributes: Object.fromEntries(
      ATTRIBUTES.map((k) => [k, Math.floor((base * weights[k] + 5) / 10)]),
    ) as AttributeXp,
  };
}

/**
 * An activity is linked to the HTS workouts it overlaps for more than half of its duration: it then gives
 * no XP and shows inside the workout (spec 2026-10-31). Workouts do not overlap each other.
 */
export function isActivityLinked(
  activity: { startedAt: string; durationSeconds: number },
  sessions: { startedAt: string; finishedAt: string }[],
): boolean {
  if (activity.durationSeconds <= 0) return false;
  const start = Date.parse(activity.startedAt);
  const end = start + activity.durationSeconds * 1000;
  let overlap = 0;
  for (const session of sessions) {
    const from = Math.max(start, Date.parse(session.startedAt));
    const to = Math.min(end, Date.parse(session.finishedAt));
    if (to > from) overlap += to - from;
  }
  return 2 * overlap > activity.durationSeconds * 1000;
}

/** A day a habit was marked (`local_date`, "YYYY-MM-DD"). */
export interface HabitCheckDay {
  habitId: string;
  localDate: string;
}

/** A closed cycle: the habit reached a multiple of `cycleDays` consecutive days on `localDate`. */
export interface HabitCycle {
  habitId: string;
  localDate: string;
  vitalityXp: number;
  athleteXp: number;
}

export interface HabitXp {
  cycles: HabitCycle[];
  vitalityXp: number;
  athleteXp: number;
}

/** Distinct dates in ascending order, split into runs of consecutive days. */
function consecutiveRuns(dates: string[]): string[][] {
  const runs: string[][] = [];
  let previous: number | null = null;
  for (const date of [...new Set(dates)].sort()) {
    const day = dayNumber(date);
    const last = runs[runs.length - 1];
    if (last && previous !== null && day === previous + 1) last.push(date);
    else runs.push([date]);
    previous = day;
  }
  return runs;
}

/**
 * VIT (vitality) and athlete XP of habit checks (docs/decisions/0039). In each run of consecutive marked days of a habit,
 * day n closes a cycle when n is a multiple of `cycleDays`; from `multiplierFromDay` a cycle is worth
 * `multiplier` times. Cycles are ordered by date, then habit.
 */
export function habitXp(checks: HabitCheckDay[], r: ProgressionRules = rules): HabitXp {
  const byHabit = new Map<string, string[]>();
  for (const check of checks) {
    const dates = byHabit.get(check.habitId) ?? [];
    dates.push(check.localDate);
    byHabit.set(check.habitId, dates);
  }
  const { cycleDays, multiplierFromDay, multiplier } = r.habit;
  const cycles: HabitCycle[] = [];
  for (const [habitId, dates] of byHabit) {
    for (const run of consecutiveRuns(dates)) {
      run.forEach((localDate, index) => {
        const n = index + 1;
        if (n % cycleDays !== 0) return;
        const factor = n >= multiplierFromDay ? multiplier : 1;
        cycles.push({
          habitId,
          localDate,
          vitalityXp: r.habit.vitalityXp * factor,
          athleteXp: r.habit.athleteXp * factor,
        });
      });
    }
  }
  cycles.sort((a, b) => {
    if (a.localDate !== b.localDate) return a.localDate < b.localDate ? -1 : 1;
    const x = a.habitId.toLowerCase();
    const y = b.habitId.toLowerCase();
    return x < y ? -1 : x > y ? 1 : 0;
  });
  return {
    cycles,
    vitalityXp: cycles.reduce((sum, c) => sum + c.vitalityXp, 0),
    athleteXp: cycles.reduce((sum, c) => sum + c.athleteXp, 0),
  };
}

export interface HabitStreak {
  current: number;
  best: number;
}

/**
 * Streak of one habit: consecutive marked days ending today or yesterday (today unmarked does not break it),
 * and the best run in the history.
 */
export function habitStreak(dates: string[], today: string): HabitStreak {
  const runs = consecutiveRuns(dates);
  const best = runs.reduce((max, run) => Math.max(max, run.length), 0);
  const last = runs[runs.length - 1];
  const lastDate = last?.[last.length - 1];
  const current =
    last && lastDate !== undefined && dayNumber(today) - dayNumber(lastDate) <= 1 ? last.length : 0;
  return { current, best };
}

/** What a manual jiu-jitsu log gives: athlete XP and attribute XP (PER above all). */
export interface JiuJitsuXp {
  xp: number;
  attributes: AttributeXp;
}

/**
 * XP of a jiu-jitsu log (docs/decisions/0040, 0046). Only complete blocks of `blockMinutes` count, up to
 * `maxMinutes`.
 */
export function jiuJitsuXp(minutes: number, r: ProgressionRules = rules): JiuJitsuXp {
  const j = r.jiuJitsu;
  const blocks = Math.floor(Math.min(Math.max(minutes, 0), j.maxMinutes) / j.blockMinutes);
  return {
    xp: blocks * j.athleteXp,
    attributes: Object.fromEntries(
      ATTRIBUTES.map((k) => [k, blocks * (j.attributes[k] ?? 0)]),
    ) as AttributeXp,
  };
}

/** Meals of one day (`local_date`): how many of the `total` planned were done; a free meal counts as done. */
export interface DietDay {
  localDate: string;
  done: number;
  total: number;
}

/** What one day, or one perfect week (dated on its Sunday), gives. */
export interface DietReward {
  localDate: string;
  kind: "full" | "almost" | "week";
  athleteXp: number;
  vitalityXp: number;
}

export interface DietXp {
  rewards: DietReward[];
  athleteXp: number;
  vitalityXp: number;
  /** Days with every meal done. */
  fullDays: number;
}

/**
 * XP of the diet (docs/decisions/0049). A day with every meal done gives `fullDayXp` of athlete XP and of VIT; with
 * exactly one missing, `almostDayXp`. A Monday-to-Sunday week with its 7 days full gives `perfectWeekXp` of athlete XP
 * more, dated on the Sunday. A day without planned meals gives nothing; a date given twice counts its last entry.
 * Rewards are ordered by date, the day before the week.
 */
export function dietXp(days: DietDay[], r: ProgressionRules = rules): DietXp {
  const byDay = new Map<number, DietDay>();
  for (const day of days) byDay.set(dayNumber(day.localDate), day);
  const rewards: DietReward[] = [];
  const fullByWeek = new Map<number, number>();
  let fullDays = 0;
  for (const number of [...byDay.keys()].sort((a, b) => a - b)) {
    const day = byDay.get(number) as DietDay;
    if (day.total <= 0) continue;
    const done = Math.min(day.done, day.total);
    if (done === day.total) {
      fullDays += 1;
      rewards.push({
        localDate: day.localDate,
        kind: "full",
        athleteXp: r.diet.fullDayXp,
        vitalityXp: r.diet.fullDayXp,
      });
      const week = weekStart(number);
      const count = (fullByWeek.get(week) ?? 0) + 1;
      fullByWeek.set(week, count);
      if (count === 7) {
        rewards.push({
          localDate: new Date((week + 6) * DAY_MS).toISOString().slice(0, 10),
          kind: "week",
          athleteXp: r.diet.perfectWeekXp,
          vitalityXp: 0,
        });
      }
    } else if (done >= 1 && done === day.total - 1) {
      rewards.push({
        localDate: day.localDate,
        kind: "almost",
        athleteXp: r.diet.almostDayXp,
        vitalityXp: r.diet.almostDayXp,
      });
    }
  }
  return {
    rewards,
    athleteXp: rewards.reduce((sum, x) => sum + x.athleteXp, 0),
    vitalityXp: rewards.reduce((sum, x) => sum + x.vitalityXp, 0),
    fullDays,
  };
}

/**
 * Free meals still available in the Monday-to-Sunday week of `day`: `freeMealsPerWeek` minus the free meals already
 * marked in that week (`freeDates`, one entry per free meal). Never below zero.
 */
export function dietFreeMealsLeft(
  freeDates: string[],
  day: string,
  r: ProgressionRules = rules,
): number {
  const week = weekStart(dayNumber(day));
  const used = freeDates.filter((date) => weekStart(dayNumber(date)) === week).length;
  return Math.max(0, r.diet.freeMealsPerWeek - used);
}
