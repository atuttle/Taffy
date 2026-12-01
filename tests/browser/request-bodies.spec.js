const { test, expect } = require('@playwright/test');

const fixture = '/tests/fixtures/dashboard/index.cfm';
const omittedArguments = [
	'optionalstring', 'optionalnumber', 'optionalboolean', 'optionalstruct', 'optionalarray', 'optionalany',
	'runtimestruct', 'runtimearray', 'injected', 'docshidden', 'colondashboardhidden', 'colondocshidden',
];

// CFML engines may serialize argument names with different casing.
function lowerKeys(object) {
	return Object.fromEntries(Object.entries(object).map(([key, value]) => [key.toLowerCase(), value]));
}

for (const nullSupport of ['false', 'true']) {
	test.describe(`dashboard with null support ${nullSupport}`, () => {
		const url = `${fixture}?dashboard&nullSupport=${nullSupport}`;

		test('renders uncastable numeric and boolean defaults', async ({ page }) => {
			await page.goto(url);
			await page.getByRole('button', { name: 'Expand all', exact: true }).click();
			const panel = page.locator('.resource-panel[data-sort-uri="/invalid-defaults"]');
			await panel.locator('.resource-header').click();
			const body = await panel.locator('.reqBody textarea').inputValue();
			expect(lowerKeys(JSON.parse(body))).toEqual({ number: '', flag: '' });
		});

		for (const verb of ['POST', 'PUT', 'PATCH']) {
			test(`sends the generated and edited ${verb} bodies`, async ({ page }) => {
				await page.goto(url);
				await page.getByRole('button', { name: 'Expand all', exact: true }).click();
				const panel = page.locator('.resource-panel[data-sort-uri="/body/{id}"]');
				const resource = panel.locator('.resource');
				const textarea = resource.locator('.reqBody textarea');
				await panel.locator('.resource-header').click();
				await resource.locator('.token-input').fill('123');
				await resource.locator('.reqMethod').selectOption(verb);
				await resource.getByText('+Query Params', { exact: true }).click();
				await resource.getByPlaceholder('name', { exact: true }).fill('nullSupport');
				await resource.getByPlaceholder('value', { exact: true }).fill(nullSupport);

				const generated = await textarea.inputValue();
				const body = JSON.parse(generated);
				const seeded = lowerKeys(body);
				expect(seeded).toEqual({
					defaultmarkup: '</script>',
					defaultstring: 'Ada',
					defaultempty: '',
					defaultnumber: 42,
					defaultzero: 0,
					defaultfalse: false,
					defaulttrue: true,
					requiredstring: '',
					requirednumber: 0,
					requiredboolean: true,
					requiredany: '',
					requiredarray: [],
					requiredstruct: {},
				});

				async function send(expectedBody) {
					const [response] = await Promise.all([
						page.waitForResponse(candidate => candidate.request().resourceType() === 'fetch'
							&& new URL(candidate.url()).pathname === fixture),
						resource.getByRole('button', { name: 'Send', exact: true }).click(),
					]);
					const requestUrl = new URL(response.url());
					expect(response.request().method()).toBe(verb);
					expect(requestUrl.searchParams.get('endpoint')).toBe('/body/123');
					expect(requestUrl.searchParams.get('nullSupport')).toBe(nullSupport);
					await expect(resource.locator('.response.show .response-status')).toHaveText(/^200\b/);
					expect(response.status()).toBe(200);

					const payload = await response.json();
					const result = lowerKeys(payload);
					expect(result.rawbody).toBe(expectedBody);
					const renderedBody = await resource.locator('.response.show .responseBody').textContent();
					expect(JSON.parse(renderedBody.replace(/\u00a0/g, ' '))).toEqual(payload);
					return {
						received: result.receivedarguments.map(key => key.toLowerCase()),
						supplied: lowerKeys(result.supplied),
					};
				}

				const { received, supplied } = await send(generated);
				expect(received).toEqual(expect.arrayContaining([...Object.keys(seeded), 'id']));
				expect(received.filter(key => omittedArguments.includes(key))).toEqual([]);
				expect(supplied.runtimearray).toEqual([]);
				expect(supplied.runtimestruct).toEqual({});
				expect(String(supplied.id)).toBe('123');
				expect(supplied.injected).toBe('server');

				const edited = JSON.stringify({ ...body, optionalString: 'chosen' });
				await textarea.fill(edited);
				const updated = await send(edited);
				expect(updated.received).toContain('optionalstring');
				expect(updated.supplied.optionalstring).toBe('chosen');
			});
		}
	});
}
