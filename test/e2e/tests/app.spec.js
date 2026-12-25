// @ts-check
const { test, expect } = require('@playwright/test');

// Flutter draws on a canvas. It also builds an accessibility tree in the page,
// but only after the hidden button for it is pressed; from then on everything
// has a role and a name, as in any other web app.
//
// The language is asked for in the address, so the tests don't depend on the
// language of the browser.
async function open(page, path = '/?lang=en') {
  await page.goto(path);
  await readScreen(page);
}

async function readScreen(page) {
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
  await expect(page.getByRole('button', { name: /^Refine onboarding copy, P2 Medium priority/ })).toBeVisible();

  await page.getByRole('button', { name: 'Back' }).click();
  await page.getByText('Profile').last().click();
  await page.getByRole('button', { name: 'Sign out' }).click();
  await page.getByRole('button', { name: 'Sign out' }).last().click(); // A guest is asked first.
  await expect(page.getByRole('button', { name: 'Continue as guest' })).toBeVisible();
});

test('an invite link to a board that is not there says so after sign-in', async ({ page }) => {
  await open(page, '/join/no-such-board?lang=en');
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

// Needs no account, so it can also run against a local build.
test('an Arabic visit lasts through a reload, until someone chooses English', async ({ page }) => {
  // What the page shows before Flutter has loaded.
  const bootstrap = '**/flutter_bootstrap.js';
  await page.route(bootstrap, (route) => route.abort());
  await page.goto('/?lang=ar');
  await expect(page.locator('#splash .wordmark')).toHaveText('فلوبورد');
  await expect(page).toHaveTitle('فلوبورد');
  await page.unroute(bootstrap);

  await open(page, '/?lang=ar');
  await expect(page.getByRole('button', { name: 'تخطي' })).toBeVisible();
  await expect(page).toHaveTitle('فلوبورد');
  await expect(page.locator('html')).toHaveAttribute('lang', 'ar');

  await page.goto('/');
  await readScreen(page);
  await expect(page.getByRole('button', { name: 'تخطي' })).toBeVisible();

  await page.getByRole('button', { name: 'English' }).click();
  await expect(page.getByRole('button', { name: 'Skip' })).toBeVisible();
  await expect(page).toHaveTitle('FlowBoard');
  await page.reload();
  await expect(page).toHaveTitle('FlowBoard');
  await readScreen(page);
  await expect(page.getByRole('button', { name: 'Skip' })).toBeVisible();
});

for (const [locale, name] of [['ar-SA', 'فلوبورد'], ['en-US', 'FlowBoard'], ['fr-FR', 'FlowBoard']]) {
  test.describe(() => {
    test.use({ locale });
    test(`a first visit with a browser in ${locale}`, async ({ page }) => {
      await page.goto('/');
      await expect(page.locator('#splash')).toHaveCount(0);
      await expect(page).toHaveTitle(name);
      await expect(page.locator('html')).toHaveAttribute('lang', locale.startsWith('ar') ? 'ar' : 'en');
    });
  });
}
