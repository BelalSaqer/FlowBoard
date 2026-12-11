// @ts-check
const { test, expect } = require('@playwright/test');

// Flutter draws on a canvas. It also builds an accessibility tree in the page,
// but only after the hidden button for it is pressed; from then on everything
// has a role and a name, as in any other web app.
async function open(page, path = '/') {
  await page.goto(path);
  await page.locator('flt-semantics-placeholder').waitFor({ state: 'attached' });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
}

async function continueAsGuest(page) {
  await page.getByRole('button', { name: 'Skip' }).click();
  await page.getByRole('button', { name: 'Continue as guest' }).click();
}

let errors;
test.beforeEach(({ page }) => {
  errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
});
test.afterEach(() => expect(errors).toEqual([]));

test('a guest finds the demo boards, opens one and signs out', async ({ page }) => {
  await open(page);
  await continueAsGuest(page);
  await page.getByRole('button', { name: /^Mobile App v2/ }).click();
  await expect(page.getByRole('button', { name: 'New task' })).toBeVisible();
  // Any guest may have moved the cards, so only that there are some is certain.
  await expect(page.getByRole('button', { name: /P[123] (High|Medium|Low) priority, assigned to/ }).first()).toBeVisible();

  await page.getByRole('button', { name: 'Back' }).click();
  await page.getByText('Profile').last().click();
  await page.getByRole('button', { name: 'Sign out' }).click();
  await expect(page.getByRole('button', { name: 'Continue as guest' })).toBeVisible();
});

test('an invite link to a board that is not there says so after sign-in', async ({ page }) => {
  await open(page, '/join/no-such-board');
  await continueAsGuest(page);
  await expect(page.getByText("This invite link doesn't work any more.").first()).toBeVisible();
});

test('Google sign-in opens its popup', async ({ page }) => {
  await open(page);
  await page.getByRole('button', { name: 'Skip' }).click();
  const popup = page.waitForEvent('popup');
  await page.getByRole('button', { name: /Continue with Google/ }).click();
  await expect(async () => expect((await popup).url()).toContain('google')).toPass();
});
