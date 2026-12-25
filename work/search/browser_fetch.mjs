// Fallback fetch through a local Chromium/Playwright for pages that plain HTTP
// does not return (or returns blocked). Prints HTML to stdout.
//
// Usage: node browser_fetch.mjs <url>
// Environment:
//   PLAYWRIGHT_MODULE  path to playwright's index.mjs (optional; auto-detected)
//   CHROME_PATH        Chromium/Chrome binary (optional; auto-detected)
import { existsSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const url = process.argv[2];
if (!url) {
  console.error('chybí URL');
  process.exit(2);
}

const playwrightCandidates = [
  process.env.PLAYWRIGHT_MODULE,
  'playwright',
  join(homedir(), '.config/opencode/node_modules/playwright/index.mjs'),
  '/usr/lib/node_modules/playwright/index.mjs',
  '/usr/local/lib/node_modules/playwright/index.mjs',
].filter(Boolean);

let chromium;
for (const candidate of playwrightCandidates) {
  if (candidate.startsWith('/') && !existsSync(candidate)) continue;
  try {
    const mod = await import(candidate.startsWith('/') ? pathToFileURL(candidate).href : candidate);
    if (mod.chromium) {
      chromium = mod.chromium;
      break;
    }
  } catch {
    // try next candidate
  }
}
if (!chromium) {
  console.error(
    'playwright module not found; install it or set PLAYWRIGHT_MODULE=/path/to/playwright/index.mjs'
  );
  process.exit(2);
}

const chromeCandidates = [
  process.env.CHROME_PATH,
  '/snap/bin/chromium',
  '/usr/bin/chromium',
  '/usr/bin/chromium-browser',
  '/usr/bin/google-chrome',
  '/usr/bin/google-chrome-stable',
].filter(Boolean);

const executablePath = chromeCandidates.find((p) => existsSync(p));
const browser = await chromium.launch({
  ...(executablePath ? { executablePath } : {}),
  headless: true,
  args: ['--no-sandbox'],
});

try {
  const ctx = await browser.newContext({
    locale: 'cs-CZ',
    userAgent:
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0 Safari/537.36',
  });
  const page = await ctx.newPage();
  await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 45000 });
  await page.waitForTimeout(2500);
  process.stdout.write(await page.content());
} finally {
  await browser.close();
}
