import { describe, expect, it } from "vitest";
import { loadTokens, renderSwift } from "../src/index.js";
import { lineHeightPoints, parseEm, parseHex, resolveTokens } from "../src/tokens.js";

describe("resolveTokens", () => {
  it("resolves references, including chains", () => {
    const resolved = resolveTokens([
      { name: "bone", value: "#EDE6DA" },
      { name: "on-blood", value: "{bone}" },
      { name: "focus", value: "{on-blood}" },
    ]);
    expect(resolved.get("on-blood")).toBe("#EDE6DA");
    expect(resolved.get("focus")).toBe("#EDE6DA");
  });

  it("rejects unknown and circular references", () => {
    expect(() => resolveTokens([{ name: "a", value: "{missing}" }])).toThrow(/Unknown/);
    expect(() =>
      resolveTokens([
        { name: "a", value: "{b}" },
        { name: "b", value: "{a}" },
      ]),
    ).toThrow(/Circular/);
  });
});

describe("units", () => {
  it("converts em tracking and line heights to points", () => {
    expect(parseEm("0.02em", 22)).toBeCloseTo(0.44);
    expect(lineHeightPoints(1.1, 28)).toBeCloseTo(30.8);
    expect(lineHeightPoints("22px", 15)).toBe(22);
    expect(parseHex("#C8102E")).toEqual([200, 16, 46]);
  });
});

describe("renderSwift", () => {
  const swift = renderSwift(loadTokens());

  it("marks the file as generated", () => {
    expect(swift.startsWith("// Arquivo gerado, não editar.")).toBe(true);
  });

  it("emits resolved colors and text styles", () => {
    expect(swift).toContain(
      "public let primary = Color(.sRGB, red: 0.231, green: 0.51, blue: 0.965) // #3B82F6",
    );
    expect(swift).toMatch(/public let text = Color\(.*\) \/\/ #F2F4F8/);
    for (const [name, hex] of [
      ["rankE", "#9CA3AF"],
      ["rankD", "#4ADE80"],
      ["rankC", "#38BDF8"],
      ["rankB", "#A78BFA"],
      ["rankA", "#FB923C"],
      ["rankS", "#FACC15"],
    ]) {
      expect(swift).toMatch(new RegExp(`public let ${name} = Color\\(.*\\) // ${hex}`));
    }
    expect(swift).toContain(
      'public static let uiTitle = HTSTextStyle(name: "ui-title", size: 32, weight: 700, lineHeight: 36.8, tracking: -0.32)',
    );
    expect(swift).toContain("public static let space5: CGFloat = 20");
    expect(swift).toContain("public static let lg: CGFloat = 26");
  });
});

describe("app colours", () => {
  const colors = resolveTokens(loadTokens().color.tokens);
  const luminance = (name: string) => {
    const channel = (c: number) => {
      const v = c / 255;
      return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
    };
    const [r = 0, g = 0, b = 0] = parseHex(colors.get(name) ?? "").map(channel);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  };
  const contrast = (a: string, b: string) => {
    const hi = Math.max(luminance(a), luminance(b));
    const lo = Math.min(luminance(a), luminance(b));
    return (hi + 0.05) / (lo + 0.05);
  };

  it("keep their contrast (WCAG)", () => {
    expect(contrast("on-primary", "primary")).toBeGreaterThanOrEqual(4.5);
    expect(contrast("text", "surface")).toBeGreaterThanOrEqual(7);
    expect(contrast("primary", "surface")).toBeGreaterThanOrEqual(4.5);
    for (const rank of ["e", "d", "c", "b", "a", "s"]) {
      expect(contrast(`rank-${rank}`, "surface")).toBeGreaterThanOrEqual(4.5);
    }
  });
});
