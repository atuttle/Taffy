component extends="testbox.system.BaseSpec" {

	private struct function apiRequest(
		string query = "endpoint=/echo",
		string config = "",
		string method = "GET",
		string body = ""
	) {
		var result = {};
		var requestURL = "http://#cgi.server_name#:#cgi.server_port#/tests/testapi/index.cfm?" & arguments.query;
		if (len(arguments.config)) {
			requestURL &= "&robotsConfig=" & arguments.config;
		}
		cfhttp(url=requestURL, method=arguments.method, result="result", timeout=10) {
			if (len(arguments.body)) {
				cfhttpparam(type="header", name="Content-Type", value="application/json");
				cfhttpparam(type="body", value=arguments.body);
			}
		}
		return result;
	}

	function run() {
		describe("API robots policy", function() {
			it("sends only noindex by default", function() {
				var res = apiRequest();
				expect(val(res.statusCode)).toBe(200);
				expect(res.responseHeader["X-Robots-Tag"]).toBe("noindex");
			});

			it("applies the default to HEAD and no-content responses", function() {
				var head = apiRequest(method="HEAD");
				expect(val(head.statusCode)).toBe(405);
				expect(head.responseHeader["X-Robots-Tag"]).toBe("noindex");
				var empty = apiRequest(query="endpoint=/echo&robotsScenario=noContent");
				expect(val(empty.statusCode)).toBe(204);
				expect(empty.responseHeader["X-Robots-Tag"]).toBe("noindex");
			});

			it("applies the default to routing errors and exceptions", function() {
				var missing = apiRequest(query="endpoint=/missing");
				expect(val(missing.statusCode)).toBe(404);
				expect(missing.responseHeader["X-Robots-Tag"]).toBe("noindex");
				var failed = apiRequest(query="endpoint=/echo&robotsScenario=error");
				expect(val(failed.statusCode)).toBe(500);
				expect(failed.responseHeader["X-Robots-Tag"]).toBe("noindex");
			});

			it("can omit the header globally", function() {
				for (var query in ["endpoint=/echo", "endpoint=/missing", "endpoint=/echo&robotsScenario=error"]) {
					var res = apiRequest(query=query, config="disabled");
					expect(res.responseHeader).notToHaveKey("X-Robots-Tag");
				}
			});

			it("supports a custom global policy", function() {
				var res = apiRequest(config="custom");
				expect(res.responseHeader["X-Robots-Tag"]).toBe("noindex, nofollow");
			});

			it("allows globalHeaders to override the policy, including routing errors", function() {
				for (var query in ["endpoint=/echo", "endpoint=/missing"]) {
					var res = apiRequest(query=query, config="global");
					expect(res.responseHeader["X-Robots-Tag"]).toBe("all, nofollow");
				}
			});

			// Lucee 5 has no case-sensitive struct type.
			it(title="matches header names case-insensitively in case-sensitive global structs", body=function() {
				for (var query in ["endpoint=/echo", "endpoint=/missing"]) {
					var res = apiRequest(query=query, config="caseSensitive");
					expect(res.responseHeader["X-Robots-Tag"]).toBe("all");
				}
			}, skip=structKeyExists(server, "lucee") && val(server.lucee.version) < 6);

			it("keeps the default when unrelated global headers are configured", function() {
				var res = apiRequest(config="otherHeaders");
				expect(res.responseHeader["X-Robots-Tag"]).toBe("noindex");
				expect(res.responseHeader["X-Test-Header"]).toBe("present");
				var missing = apiRequest(query="endpoint=/missing", config="otherHeaders");
				expect(val(missing.statusCode)).toBe(404);
				expect(missing.responseHeader["X-Robots-Tag"]).toBe("noindex");
				expect(missing.responseHeader).notToHaveKey("X-Test-Header");
			});

			it("allows per-response overrides of the default, configured, and disabled policies", function() {
				for (var config in ["", "custom", "global", "disabled"]) {
					var res = apiRequest(query="endpoint=/echo&robotsScenario=override", config=config);
					expect(res.responseHeader["X-Robots-Tag"]).toBe("all");
				}
			});

			it("allows a deserializer error to override the robots policy", function() {
				var res = apiRequest(config="deserializer", method="POST", body="{}");
				expect(val(res.statusCode)).toBe(400);
				expect(res.responseHeader["X-Robots-Tag"]).toBe("all");
				expect(res.responseHeader["X-Deserializer"]).toBe("fixture");
			});

			it("leaves dashboard, public docs, and OpenAPI responses without an API robots policy", function() {
				for (var view in ["dashboard", "docs", "openapi", "swagger"]) {
					var res = apiRequest(query=view, config="global");
					expect(val(res.statusCode)).toBe(200);
					expect(res.responseHeader).notToHaveKey("X-Robots-Tag");
				}
			});
		});
	}

}
