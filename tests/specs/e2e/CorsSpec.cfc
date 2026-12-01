component extends="testbox.system.BaseSpec" {

	private struct function apiRequest(
		string mode = "disabled",
		string uri = "/echo",
		string method = "GET",
		struct headers = {"Origin": "https://allowed.example"}
	) {
		var result = {};
		var requestUrl = "http://#cgi.server_name#:#cgi.server_port#/tests/corsapi/index.cfm?endpoint=#arguments.uri#";
		if (arguments.mode != "default") {
			requestUrl &= "&cors=" & arguments.mode;
		}
		cfhttp(url=requestUrl, method=arguments.method, result="result", timeout=10) {
			for (var name in arguments.headers) {
				cfhttpparam(type="header", name=name, value=arguments.headers[name]);
			}
		}
		return {status: val(result.statusCode), headers: result.responseHeader};
	}

	private void function expectNoAutomaticCors(required struct headers) {
		expect(arguments.headers).notToHaveKey("Access-Control-Allow-Origin");
		expect(arguments.headers).notToHaveKey("Access-Control-Allow-Credentials");
		expect(arguments.headers).notToHaveKey("Access-Control-Allow-Methods");
		expect(arguments.headers).notToHaveKey("Access-Control-Allow-Headers");
	}

	function run() {
		describe("CORS configuration over HTTP", function() {
			it("does not add automatic headers when false or unset, including the empty-string workaround", function() {
				for (var mode in ["default", "disabled", "false-string", "empty"]) {
					var res = apiRequest(mode=mode);
					expect(res.status).toBe(200);
					expectNoAutomaticCors(res.headers);
				}
			});

			it("does not synthesize OPTIONS when CORS is disabled", function() {
				var res = apiRequest(method="OPTIONS", headers={
					"Origin": "https://allowed.example",
					"Access-Control-Request-Method": "GET",
					"Access-Control-Request-Headers": "X-Custom-Header"
				});
				expect(res.status).toBe(405);
				expectNoAutomaticCors(res.headers);
				expect(listFindNoCase(res.headers.Allow, "OPTIONS")).toBe(0);
			});

			it("preserves custom resource OPTIONS headers without duplicates when disabled", function() {
				var res = apiRequest(uri="/cors-custom", method="OPTIONS", headers={
					"Origin": "https://allowed.example",
					"Access-Control-Request-Method": "GET",
					"Access-Control-Request-Headers": "X-Custom-Header"
				});
				expect(res.status).toBe(200);
				expect(res.headers["Access-Control-Allow-Origin"]).toBe("*");
				expect(res.headers["Access-Control-Allow-Headers"]).toBe("X-Custom-Header");
				expect(res.headers).notToHaveKey("Access-Control-Allow-Methods");
			});

			it("preserves explicit global headers when automatic CORS is disabled", function() {
				var res = apiRequest(mode="global");
				expect(res.status).toBe(200);
				expect(res.headers["Access-Control-Allow-Origin"]).toBe("*");
				expect(res.headers["Access-Control-Allow-Headers"]).toBe("X-Global-Header");
				expect(res.headers).notToHaveKey("Access-Control-Allow-Methods");
			});

			it("keeps wildcard CORS and automatic preflight for true", function() {
				var res = apiRequest(mode="enabled", method="OPTIONS", headers={
					"Origin": "https://allowed.example",
					"Access-Control-Request-Method": "GET",
					"Access-Control-Request-Headers": "X-Requested-By-Test"
				});
				expect(res.status).toBe(200);
				expect(res.headers["Access-Control-Allow-Origin"]).toBe("*");
				expect(listFindNoCase(res.headers["Access-Control-Allow-Methods"], "OPTIONS")).toBeGT(0);
				expect(listFindNoCase(res.headers["Access-Control-Allow-Headers"], "X-Requested-By-Test")).toBeGT(0);
			});

			it("keeps automatic CORS on resource errors when enabled", function() {
				var res = apiRequest(mode="enabled", uri="/cors-custom", method="POST");
				expect(res.status).toBe(500);
				expect(res.headers["Access-Control-Allow-Origin"]).toBe("*");
			});

			it("keeps allowlisted origins and credentials", function() {
				var res = apiRequest(mode="allowlist", method="OPTIONS", headers={
					"Origin": "https://other.example",
					"Access-Control-Request-Method": "GET"
				});
				expect(res.status).toBe(200);
				expect(res.headers["Access-Control-Allow-Origin"]).toBe("https://other.example");
				expect(res.headers["Access-Control-Allow-Credentials"]).toBe("true");
				expect(listFindNoCase(res.headers["Access-Control-Allow-Methods"], "OPTIONS")).toBeGT(0);
				expect(res.headers["Access-Control-Allow-Headers"]).toInclude("Content-Type");
			});

			it("does not grant an origin outside the allowlist", function() {
				var res = apiRequest(mode="allowlist", headers={"Origin": "https://denied.example"});
				expect(res.status).toBe(200);
				expect(res.headers).notToHaveKey("Access-Control-Allow-Origin");
				expect(res.headers).notToHaveKey("Access-Control-Allow-Credentials");
			});

			it("does not add automatic CORS headers without an Origin", function() {
				var res = apiRequest(mode="enabled", headers={});
				expect(res.status).toBe(200);
				expectNoAutomaticCors(res.headers);
			});
		});
	}

}
