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
	}

}
