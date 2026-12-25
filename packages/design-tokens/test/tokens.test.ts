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
      ["rankC", "#2DD4BF"],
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
  const relative = (rgb: number[]) => {
    const [r = 0, g = 0, b = 0] = rgb.map((c) => {
      const v = c / 255;
      return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
    });
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  };
  const luminance = (name: string) => relative(parseHex(colors.get(name) ?? ""));
  const contrast = (a: string, b: string) => {
    const hi = Math.max(luminance(a), luminance(b));
    const lo = Math.min(luminance(a), luminance(b));
    return (hi + 0.05) / (lo + 0.05);
  };

  it("keep their contrast (WCAG)", () => {
    expect(contrast("on-primary", "primary")).toBeGreaterThanOrEqual(4.5);
    expect(contrast("text", "surface")).toBeGreaterThanOrEqual(7);
    expect(contrast("primary", "surface")).toBeGreaterThanOrEqual(4.5);
    // The ghost button label sits on `surface-raised`, where `primary` would not reach 4.5.
    expect(contrast("text", "surface-raised")).toBeGreaterThanOrEqual(7);
  });

  it("keep the rank letter readable on its own tinted mark", () => {
    const fill = Number(
      loadTokens().opacity.tokens.find((token) => token.name === "opacity-rank-fill")?.value,
    );
    expect(fill).toBeGreaterThan(0);
    for (const rank of ["e", "d", "c", "b", "a", "s"]) {
      // The mark is the rank colour at `opacity-rank-fill` over `surface`.
      const [r = 0, g = 0, b = 0] = parseHex(colors.get(`rank-${rank}`) ?? "");
      const [sr = 0, sg = 0, sb = 0] = parseHex(colors.get("surface") ?? "");
      const mix = (c: number, s: number) => Math.round(c * fill + s * (1 - fill));
      const mark = relative([mix(r, sr), mix(g, sg), mix(b, sb)]);
      const letter = luminance(`rank-${rank}`);
      expect(
        (Math.max(letter, mark) + 0.05) / (Math.min(letter, mark) + 0.05),
      ).toBeGreaterThanOrEqual(4.5);
    }
  });
});
