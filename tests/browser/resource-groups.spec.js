const { test, expect } = require('@playwright/test');

for (const view of ['dashboard', 'docs']) {
	test.describe(view, () => {
		const url = `/tests/testapi/index.cfm?${view}`;
		const storeKey = view === 'dashboard' ? 'taffyDashboardSort' : 'taffyDocsSort';

		test('groups, filters, and sorts rendered resources while preserving state', async ({ page }) => {
			const errors = [];
			page.on('pageerror', error => errors.push(error.message));
			await page.goto(url);

			const accordion = page.locator('#resourcesAccordion');
			const panels = accordion.locator('.resource-panel');
			const groups = accordion.locator('.resource-group');
			const controls = page.getByRole('group', { name: 'Resource groups' });
			const search = page.getByPlaceholder('Filter... (ESC to clear)');
			const sortButton = mode => page.locator(`[data-sort="${mode}"]`);
			const groupLabel = 'Messaging & "Mail"';
			const messaging = groups.filter({ has: page.getByText(groupLabel, { exact: true }) });
			const echo = groups.filter({ has: page.getByText('echo', { exact: true }) });
			const inbox = accordion.locator('.resource-panel[data-sort-uri="/inbox"]');
			const content = inbox.locator('.resource-content');
			const runnerUri = inbox.locator('.resourceUri');

			await expect(panels).toHaveCount(4);
			await expect(page.locator('.sort-picker')).toHaveAttribute('data-default-view', 'group');
			await expect(sortButton('group')).toHaveAttribute('aria-pressed', 'true');
			await expect(controls).toBeVisible();
			await expect(groups).toHaveCount(2);
			await expect(accordion.locator('.resource-group[open]')).toHaveCount(0);
			const originalPanels = await panels.evaluateAll(elements => elements.map(panel => ({
				name: panel.dataset.sortName,
				uri: panel.dataset.sortUri,
				match: Number(panel.dataset.sortMatch),
				label: panel.querySelector('.resource-uri').textContent,
			})));

			await controls.getByRole('button', { name: 'Expand all' }).click();
			await expect(groups.locator('summary')).toHaveText(['echo', groupLabel]);
			await expect(messaging.locator('.resource-panel')).toHaveCount(2);
			await expect(messaging.locator('.resource-panel').first()).toHaveAttribute('data-group', groupLabel);
			await expect(accordion.getByText('/echo/{id}', { exact: true })).toBeVisible();

			const collapse = controls.getByRole('button', { name: 'Collapse all' });
			const expand = controls.getByRole('button', { name: 'Expand all' });
			await collapse.click();
			await expect(accordion.locator('.resource-group[open]')).toHaveCount(0);
			await expand.click();
			await expect(accordion.locator('.resource-group[open]')).toHaveCount(2);

			await expect(inbox.locator('.resource-name')).toHaveText('Your inbox');
			await inbox.locator('.resource-header').click();
			await expect(content).toBeVisible();
			if (view === 'dashboard') await runnerUri.fill('/inbox?draft=1');
			await messaging.locator('summary').click();
			await echo.locator('summary').click();
			await search.fill('/inbox');
			await expect(messaging).toHaveJSProperty('open', true);
			await expect(groups.filter({ visible: true })).toHaveCount(1);
			await expect(panels.filter({ visible: true }).locator('.resource-uri')).toHaveText(['/inbox']);

			await collapse.click();
			await expect(messaging).toHaveJSProperty('open', false);
			await expect(content).toHaveClass(/\bopen\b/);
			if (view === 'dashboard') await expect(runnerUri).toHaveValue('/inbox?draft=1');
			await expand.click();
			await expect(messaging).toHaveJSProperty('open', true);
			await expect(echo).toHaveJSProperty('open', false);

			await sortButton('uri').click();
			await expect(groups).toHaveCount(0);
			await expect(panels.filter({ visible: true }).locator('.resource-uri')).toHaveText(['/inbox']);
			await sortButton('group').click();
			await search.clear();
			await expect(messaging).toHaveJSProperty('open', false);
			const filteredOut = accordion.locator('.resource-panel[style*="display: none"]');
			await expect(filteredOut).toHaveCount(0);

			await search.fill('Messaging');
			await expect(panels.filter({ visible: true }).locator('.resource-uri')).toHaveText(['/echo', '/inbox']);
			await search.fill('Your inbox');
			await expect(panels.filter({ visible: true }).locator('.resource-uri')).toHaveText(['/inbox']);
			await search.fill('does-not-exist');
			await expect(groups.filter({ visible: true })).toHaveCount(0);
			await search.press('Escape');
			await expect(search).toHaveValue('');
			await expect(filteredOut).toHaveCount(0);

			for (const mode of ['name', 'uri', 'match']) {
				await sortButton(mode).click();
				await expect(controls).toBeHidden();
				const expectedOrder = [...originalPanels]
					.sort((a, b) => mode === 'match' ? a.match - b.match : a[mode].localeCompare(b[mode]))
					.map(panel => panel.label);
				await expect(accordion.locator(':scope > .resource-panel .resource-uri')).toHaveText(expectedOrder);
			}

			await sortButton('group').click();
			await expect(groups).toHaveCount(2);
			await expect(panels).toHaveCount(4);
			await expect(content).toHaveClass(/\bopen\b/);
			if (view === 'dashboard') {
				await messaging.locator('summary').click();
				await expect(runnerUri).toHaveValue('/inbox?draft=1');
				await inbox.getByRole('button', { name: 'Send', exact: true }).click();
				await expect(inbox.locator('.response.show .response-status')).toHaveText(/^200\b/);
				await expect(inbox.locator('.response.show .responseBody')).toContainText('inbox');
			}

			expect(await page.evaluate(key => localStorage.getItem(key), storeKey)).toBe('group');
			await page.goto(`${url}&defaultView=name`);
			await expect(sortButton('group')).toHaveAttribute('aria-pressed', 'true');
			await expect(groups).toHaveCount(2);
			await expect(accordion.locator('.resource-group[open]')).toHaveCount(0);
			expect(errors).toEqual([]);
		});

		for (const mode of ['name', 'uri', 'match', 'group']) {
			test(`starts in the configured ${mode} view`, async ({ page }) => {
				await page.goto(`${url}&defaultView=${mode}`);
				await expect(page.locator('.sort-picker')).toHaveAttribute('data-default-view', mode);
				await expect(page.locator('.sort-btn.active')).toHaveAttribute('data-sort', mode);
				await expect(page.locator('.group-controls')).toHaveJSProperty('hidden', mode !== 'group');
			});
		}

		test('prefers a saved view and falls back for an invalid saved view', async ({ page }) => {
			await page.goto(url);
			await page.locator('[data-sort="uri"]').click();
			await page.goto(url);
			await expect(page.locator('.sort-btn.active')).toHaveAttribute('data-sort', 'uri');

			await page.evaluate(key => localStorage.setItem(key, 'unknown'), storeKey);
			await page.reload();
			await expect(page.locator('.sort-btn.active')).toHaveAttribute('data-sort', 'group');
		});

		for (const invalid of ['unknown', 'structured']) {
			const fallback = invalid === 'structured' ? 'group' : 'name';
			test(`falls back to ${fallback} for the ${invalid} configured view`, async ({ page }) => {
				await page.goto(`${url}&defaultView=${invalid}`);
				if (invalid === 'structured') {
					await expect(page.locator('.sort-picker')).toHaveAttribute('data-default-view', 'group');
				}
				await expect(page.locator('.sort-btn.active')).toHaveAttribute('data-sort', fallback);
			});
		}
	});
}
