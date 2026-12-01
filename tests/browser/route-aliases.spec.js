const { test, expect } = require('@playwright/test');

const fixture = '/tests/fixtures/dashboard/index.cfm';
const uris = ['/alias/{id}', '/alias'];

// A resource with route aliases renders one panel per URI. Each control must open its own panel's section.
for (const view of ['dashboard', 'docs']) {
	for (const uri of uris) {
		test(`${view}: the ${uri} controls open their own panel`, async ({ page }) => {
			await page.goto(`${fixture}?${view}`);
			await page.getByRole('button', { name: 'Expand all', exact: true }).click();
			const panel = (path) => page.locator(`.resource-panel[data-sort-uri="${path}"]`);
			const others = uris.filter((path) => path !== uri);

			await panel(uri).locator('.resource-header').click();
			await expect(panel(uri).locator('.resource-content')).toHaveClass(/\bopen\b/);
			for (const other of others) {
				await expect(panel(other).locator('.resource-content')).not.toHaveClass(/\bopen\b/);
			}

			if (view === 'dashboard') {
				await panel(uri).getByRole('button', { name: 'Documentation' }).click();
			}
			// Inputs, then Sample Response
			const triggers = panel(uri).locator('.doc-accordion-trigger');
			await expect(triggers).toHaveCount(2);
			for (let i = 0; i < 2; i++) {
				await triggers.nth(i).click();
				await expect(panel(uri).locator('.doc-accordion-content').nth(i)).toHaveClass(/\bopen\b/);
				for (const other of others) {
					await expect(panel(other).locator('.doc-accordion-content').nth(i)).not.toHaveClass(/\bopen\b/);
				}
			}
		});
	}
}
