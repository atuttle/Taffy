const { defineConfig } = require('@playwright/test');

module.exports = defineConfig({
	testDir: '.',
	timeout: 60_000,
	workers: process.env.CI ? 1 : undefined,
	reporter: [['list'], ['html', { open: 'never' }]],
	use: {
		baseURL: process.env.TAFFY_TEST_BASE_URL || 'http://localhost:8080',
		browserName: 'chromium',
		screenshot: 'only-on-failure',
		trace: 'retain-on-failure',
	},
});
