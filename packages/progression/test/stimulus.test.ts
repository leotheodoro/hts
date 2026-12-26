import { describe, expect, it } from "vitest";
import { type Stimulus, stimulusWeights } from "../src/index.js";

describe("stimulusWeights", () => {
  // The Swift side reads an unknown stimulus as no weight; a thrown error here would be a divergence.
  it("gives nothing for a stimulus the rules do not know", () => {
    expect(stimulusWeights(["unknown" as Stimulus])).toEqual({
      strength: 0,
      agility: 0,
      perception: 0,
      vitality: 0,
      intelligence: 0,
    });
  });

  it("still counts the known stimuli beside an unknown one", () => {
    expect(stimulusWeights(["unknown" as Stimulus, "strength"]).strength).toBe(10);
  });
});
