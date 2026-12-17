import tokens from "@hts/design-tokens/app-tokens.json";

// The app's design tokens as CSS custom properties (`--background`, `--primary`, `--radius-lg`, `--space-5`):
// app-tokens.json stays the only source of the values, in the app and on the site (docs/decisions/0044).

interface Token {
  name: string;
  value: string;
}

const groups = ["color", "spacing", "radius", "stroke", "opacity"] as const;

export function tokenCss(): string {
  const lines = groups.flatMap((group) =>
    ((tokens as Record<string, { tokens?: Token[] }>)[group]?.tokens ?? []).map(
      (token) => `--${token.name}: ${token.value};`,
    ),
  );
  // The app uses San Francisco; on the web the system stack resolves to it on Apple devices.
  lines.push(
    `--font-system: -apple-system, BlinkMacSystemFont, "SF Pro Text", system-ui, sans-serif;`,
  );
  return `:root{${lines.join("")}}`;
}
