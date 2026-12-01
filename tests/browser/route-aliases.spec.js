const { test, expect } = require('@playwright/test');

const fixture = '/tests/fixtures/dashboard/index.cfm';
const uris = ['/alias/{id}', '/alias'];

// A resource with route aliases renders one panel per URI. Each header must open its own panel.
for (const view of ['dashboard', 'docs']) {
	for (const uri of uris) {
		test(`${view}: the ${uri} header opens its own panel`, async ({ page }) => {
			await page.goto(`${fixture}?${view}`);
			const content = (path) => page.locator(`.resource-panel[data-sort-uri="${path}"] > .resource-content`);
			await page.locator(`.resource-panel[data-sort-uri="${uri}"] .resource-header`).click();
			await expect(content(uri)).toHaveClass(/\bopen\b/);
			for (const other of uris.filter((path) => path !== uri)) {
				await expect(content(other)).not.toHaveClass(/\bopen\b/);
			}
		});
	}
}
