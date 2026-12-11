// @ts-check
const { defineConfig, devices } = require('@playwright/test');

module.exports = defineConfig({
  testDir: './tests',
  fullyParallel: true,
  retries: 1,
  timeout: 60_000,
  expect: { timeout: 20_000 }, // A first guest sign-in can take a while.
  reporter: 'list',
  use: {
    baseURL: process.env.FLOWBOARD_URL || 'https://flowboard-app-7539.web.app',
    screenshot: 'only-on-failure',
    trace: 'retain-on-failure',
  },
  projects: [
    { name: 'chromium', use: { ...devices['Desktop Chrome'], viewport: { width: 400, height: 850 } } },
  ],
});
