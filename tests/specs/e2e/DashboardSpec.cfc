component extends="testbox.system.BaseSpec" {

	function run() {
		describe("resource grouping markup", function() {
			it("uses the same groups, full URIs, and names in dashboard and docs", function() {
				for (var view in ["dashboard", "docs"]) {
					var result = {};
					cfhttp(url="http://#cgi.server_name#:#cgi.server_port#/tests/testapi/index.cfm?#view#", result="result", timeout=10);
					expect(val(result.statusCode)).toBe(200);
					var labels = [];
					for (var attribute in reMatch('data-group="[^"]*"', result.fileContent)) {
						arrayAppend(labels, xmlParse("<resource " & attribute & " />").xmlRoot.xmlAttributes["data-group"]);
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
