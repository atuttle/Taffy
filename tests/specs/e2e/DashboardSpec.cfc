component extends="testbox.system.BaseSpec" {

	function run() {
		describe("resource grouping markup", function() {
			it("uses the same groups, full URIs, and names in dashboard and docs", function() {
				for (var view in ["dashboard", "docs"]) {
					var result = {};
					cfhttp(url="http://#cgi.server_name#:#cgi.server_port#/tests/testapi/index.cfm?#view#", result="result", timeout=10);
					expect(val(result.statusCode)).toBe(200);
					var labels = [];
					var marker = 'data-group="';
					var attributeStart = find(marker, result.fileContent);
					while (attributeStart) {
						var attributeEnd = find('"', result.fileContent, attributeStart + len(marker));
						var attribute = mid(result.fileContent, attributeStart, attributeEnd - attributeStart + 1);
						arrayAppend(labels, xmlParse("<resource " & attribute & " />").xmlRoot.xmlAttributes["data-group"]);
						attributeStart = find(marker, result.fileContent, attributeEnd + 1);
					}
					expect(labels).toInclude('Messaging & "Mail"');
					expect(labels).toInclude("echo");
					expect(result.fileContent).toInclude('data-sort="group"');
					expect(result.fileContent).toInclude('id="resourceSearch"');
					expect(result.fileContent).toInclude('>Your inbox</span>');
					expect(result.fileContent).toInclude('>/echo/{id}</code>');
				}
			});
		});

		describe("URI token argument badges", function() {
			it("labels arguments that fill a URI token as required in dashboard and docs", function() {
				for (var view in ["dashboard", "docs"]) {
					var result = {};
					cfhttp(url="http://#cgi.server_name#:#cgi.server_port#/tests/fixtures/dashboard/index.cfm?#view#", result="result", timeout=10);
					expect(val(result.statusCode)).toBe(200, view);
					expect(paramBadges(result.fileContent, "/connect/{os}/{ID:[0-9]+}", "get"))
						.toBe(["required os", "required id", "optional jsonData", "optional appId"], view & ": tokens required, other args unchanged");
					expect(paramBadges(result.fileContent, "/connect/{os}", "get"))
						.toBe(["required os", "optional id", "optional jsonData", "optional appId"], view & ": only this URI's tokens are required");
					expect(paramBadges(result.fileContent, "/connect/{os}/{ID:[0-9]+}", "put"))
						.toBe(["required OS", "optional note"], view & ": token names match without case, hidden args stay hidden");
				}
			});
		});
	}

	// Returns "<badge> <name>" for each documented input of one verb on one resource URI.
	private array function paramBadges(required string html, required string uri, required string verb) {
		var panelStart = find('<code class="resource-uri">#arguments.uri#</code>', arguments.html);
		expect(panelStart).toBeGT(0, "#arguments.uri# renders");
		var panelEnd = find('class="resource-panel"', arguments.html, panelStart);
		var panel = mid(arguments.html, panelStart, (panelEnd ? panelEnd : len(arguments.html) + 1) - panelStart);
		var sectionStart = reFindNoCase('<h5 class="doc-verb-title">\s*#arguments.verb#\s*</h5>', panel);
		expect(sectionStart).toBeGT(0, "#arguments.verb# docs render for #arguments.uri#");
		var sectionEnd = find('<h5 class="doc-verb-title"', panel, sectionStart + 1);
		var section = mid(panel, sectionStart, (sectionEnd ? sectionEnd : len(panel) + 1) - sectionStart);
		var pattern = '<span class="param-badge param-(required|optional)">[^<]*</span>\s*(?:<span class="param-type">[^<]*</span>\s*)?<span class="param-name">([^<]+)</span>';
		var badges = [];
		var match = reFindNoCase(pattern, section, 1, true);
		while (match.pos[1]) {
			arrayAppend(badges, mid(section, match.pos[2], match.len[2]) & " " & mid(section, match.pos[3], match.len[3]));
			match = reFindNoCase(pattern, section, match.pos[1] + match.len[1], true);
		}
		return badges;
	}

}
