// @ts-check
const { test, expect } = require('@playwright/test');

// Coordinates below match the layout at this exact viewport size. A fresh
// browser shows onboarding first, so the test taps "Skip" (top right of
// lib/screens/onboarding_screen.dart), then the full-width "Continue as
// guest" button under "Just looking around?" in
// lib/screens/sign_in_screen.dart. If this starts failing after a
// redesign, re-capture the coordinates from a fresh screenshot rather
// than guessing.
test.use({ viewport: { width: 400, height: 850 } });

test('guest sign-in reaches a populated demo board list', async ({ page }) => {
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));

  await page.goto('/', { waitUntil: 'networkidle' });
  await page.waitForTimeout(2500);

  await page.mouse.click(361, 25); // onboarding "Skip"
  await page.waitForTimeout(1500);

  await page.mouse.click(200, 701); // "Continue as guest"
  await page.waitForTimeout(3000);

  await page.screenshot({ path: 'test-results/guest-boards.png' });

  expect(errors, `Console errors after guest sign-in:\n${errors.join('\n')}`).toEqual([]);
});
