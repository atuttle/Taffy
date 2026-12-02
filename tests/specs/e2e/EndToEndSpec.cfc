component extends="testbox.system.BaseSpec" {

	function beforeAll() {
		// Build base URL from the server running these tests
		var port = cgi.server_port;
		var host = cgi.server_name;
		if (!len(host) || host == "") host = "localhost";
		variables.baseURL = "http://#host#:#port#/tests/testapi/index.cfm";
	}

	/**
	 * Helper: make an HTTP request to the test API
	 */
	private struct function apiRequest(
		required string uri,
		string method = "GET",
		string body = "",
		struct headers = {}
	) {
		var result = {};
		var fullURL = variables.baseURL & "?endpoint=" & arguments.uri;

		cfhttp(url=fullURL, method=arguments.method, result="result", timeout=10, charset="utf-8") {
			cfhttpparam(type="header", name="Content-Type", value="application/json");
			cfhttpparam(type="header", name="Accept", value="application/json");
			for (var h in arguments.headers) {
				cfhttpparam(type="header", name=h, value=arguments.headers[h]);
			}
			if (len(arguments.body)) {
				cfhttpparam(type="body", value=arguments.body);
			}
		}

		// ACF's HTTP result is not always mutable and has no status_code key.
		var response = {
			status_code: val(result.statusCode),
			responseheader: result.responseHeader,
			data: {}
		};
		if (structKeyExists(result, "fileContent")) {
			var responseBody = result.fileContent;
			if (!isSimpleValue(responseBody)) {
				responseBody = toString(responseBody);
			}
			responseBody = trim(responseBody);
			if (len(responseBody) && isJSON(responseBody)) {
				response.data = deserializeJSON(responseBody);
			}
		}
		return response;
	}

	function run() {

		describe("End-to-End HTTP Tests", function() {

			describe("GET requests", function() {

				it("should return 200 for a valid GET request", function() {
					var res = apiRequest("/echo");
					expect(res.status_code).toBe(200);
					expect(res.data.method).toBe("GET");
					expect(res.data.message).toBe("echo");
				});

				it("should extract URI token from path", function() {
					var res = apiRequest("/echo/42");
					expect(res.status_code).toBe(200);
					expect(res.data.id).toBe("42");
					expect(res.data.method).toBe("GET");
				});

				it("should extract multiple URI tokens", function() {
					var res = apiRequest("/echo/10/child/20");
					expect(res.status_code).toBe(200);
					expect(res.data.parentId).toBe("10");
					expect(res.data.childId).toBe("20");
				});

				it("should return JSON content type", function() {
					var res = apiRequest("/echo");
					expect(res.responseheader["Content-Type"]).toInclude("application/json");
				});

			});

			describe("Empty URI tokens", function() {

				it("should keep later tokens in place when a middle token is empty", function() {
					var res = apiRequest("/pizza//topping/olives");
					expect(res.status_code).toBe(200);
					expect(res.data.crust).toBe("");
					expect(res.data.topping).toBe("olives");
				});

				it("should pass an empty trailing token", function() {
					var res = apiRequest("/pizza/thin/topping/");
					expect(res.status_code).toBe(200);
					expect(res.data.crust).toBe("thin");
					expect(res.data.topping).toBe("");
				});

				it("should not mistake a format suffix for a token after an empty token", function() {
					var res = apiRequest("/pizza//topping/olives.json");
					expect(res.status_code).toBe(200);
					expect(res.data.crust).toBe("");
					expect(res.data.topping).toBe("olives");
				});

				it("should still enforce a token's pattern", function() {
					var res = apiRequest("/pizza/42/topping/olives");
					expect(res.status_code).toBe(404);
				});

			});

			describe("POST requests", function() {

				it("should return 201 Created", function() {
					var res = apiRequest(
						uri = "/echo",
						method = "POST",
						body = '{"name":"test","value":"123"}'
					);
					expect(res.status_code).toBe(201);
					expect(res.data.method).toBe("POST");
				});

				it("should deserialize JSON request body", function() {
					var res = apiRequest(
						uri = "/echo",
						method = "POST",
						body = '{"name":"widget","value":"abc"}'
					);
					expect(res.data.name).toBe("widget");
					expect(res.data.value).toBe("abc");
				});

			});

			describe("PUT requests", function() {

				it("should handle PUT with URI token and body", function() {
					var res = apiRequest(
						uri = "/echo/55",
						method = "PUT",
						body = '{"name":"updated"}'
					);
					expect(res.status_code).toBe(200);
					expect(res.data.method).toBe("PUT");
					expect(res.data.id).toBe("55");
					expect(res.data.name).toBe("updated");
				});

			});

			describe("DELETE requests", function() {

				it("should handle DELETE with URI token", function() {
					var res = apiRequest(uri="/echo/99", method="DELETE");
					expect(res.status_code).toBe(200);
					expect(res.data.method).toBe("DELETE");
					expect(res.data.id).toBe("99");
				});

				it("should return custom response headers", function() {
					var res = apiRequest(uri="/echo/99", method="DELETE");
					expect(res.responseheader["X-Deleted-Id"]).toBe("99");
				});

			});

			describe("Error responses", function() {

				it("should return 404 for unknown URI", function() {
					var res = apiRequest("/nonexistent/path");
					expect(res.status_code).toBe(404);
				});

				it("should return 405 for unsupported HTTP method", function() {
					// /echo/{parentId}/child/{childId} only supports GET
					var res = apiRequest(uri="/echo/1/child/2", method="DELETE");
					expect(res.status_code).toBe(405);
				});

			});

			describe("Missing required arguments", function() {

				it("should return 400 listing every missing required argument", function() {
					var res = apiRequest(uri="/required/5", method="POST", body='{}');
					expect(res.status_code).toBe(400);
					expect(res.data.error).toBe("The following required fields were missing from your request: name, email");
				});

				it("should treat a JSON null as missing", function() {
					var res = apiRequest(uri="/required/5", method="POST", body='{"name":null,"email":"ann@example.com"}');
					expect(res.status_code).toBe(400);
					expect(res.data.error).toBe("The following required fields were missing from your request: name");
				});

				it("should call the resource when required arguments are present and use declared defaults", function() {
					var res = apiRequest(uri="/required/5", method="POST", body='{"name":"Ann","email":"ann@example.com"}');
					expect(res.status_code).toBe(201);
					expect(res.data.id).toBe("5");
					expect(res.data.name).toBe("Ann");
					expect(res.data.status).toBe("draft");
					expect(res.data.note).toBe("");
				});

				it("should accept required arguments injected by onTaffyRequest", function() {
					var res = apiRequest(uri="/required/5", headers={ "X-User-Id": "9" });
					expect(res.status_code).toBe(200);
					expect(res.data.userId).toBe("9");
				});

				it("should return 400 when onTaffyRequest does not inject a required argument", function() {
					var res = apiRequest(uri="/required/5");
					expect(res.status_code).toBe(400);
					expect(res.data.error).toBe("The following required fields were missing from your request: userId");
				});

				it("should leave positional and nested argumentCollection binding to the engine", function() {
					var nested = apiRequest(uri="/required/5", method="POST", body='{"argumentCollection":{"name":"Ann"},"email":"ann@example.com"}');
					expect(nested.status_code).toBe(201);
					expect(nested.data.name).toBe("Ann");

					var positional = apiRequest(uri="/required/5", method="POST", body='{"2":"Ann","email":"ann@example.com"}');
					expect(positional.status_code).toBe(201);
					expect(positional.data.name).toBe("Ann");
				});

				it("should serve a cached response without checking arguments", function() {
					var res = apiRequest(uri="/required/5", headers={ "X-Test-Cache-Hit": "true" });
					expect(res.status_code).toBe(200);
					expect(res.data.cached).toBeTrue();
				});

				it("should let the application override the response", function() {
					var res = apiRequest(uri="/required/5", method="POST", body='{}', headers={ "X-Custom-Missing-Arguments": "true" });
					expect(res.status_code).toBe(422);
					expect(res.data.missing).toBe(["name", "email"]);
				});

				it("should match the engine when null support is enabled", function() {
					var missing = apiRequest(uri="/required/5&nullSupport=true", method="POST", body='{"email":"ann@example.com"}');
					if (structKeyExists(server, "lucee")) {
						// Lucee still refuses to call a method without its required arguments.
						expect(missing.status_code).toBe(400);
						expect(missing.data.error).toBe("The following required fields were missing from your request: name");
					} else {
						// ACF passes null for a required argument missing from an argumentCollection.
						expect(missing.status_code).toBe(201);
					}

					var explicitNull = apiRequest(uri="/required/5&nullSupport=true", method="POST", body='{"name":null,"email":"ann@example.com"}');
					expect(explicitNull.status_code).toBe(201);
				});

				it("should not turn a missing argument inside the resource into a 400", function() {
					var res = apiRequest(uri="/required/5", method="PUT", body='{}');
					expect(res.status_code).toBe(500);
				});

			});

			describe("X-HTTP-Method-Override", function() {

				it("should support method tunneling via header", function() {
					var res = apiRequest(
						uri = "/echo/77",
						method = "POST",
						headers = { "X-HTTP-Method-Override": "PUT" },
						body = '{"name":"tunneled"}'
					);
					expect(res.data.method).toBe("PUT");
					expect(res.data.id).toBe("77");
					expect(res.data.name).toBe("tunneled");
				});

			});

			describe("Taffy metadata", function() {

				it("should let a resource read its merged metadata", function() {
					var res = apiRequest("/metadata");
					expect(res.status_code).toBe(200);
					expect(res.data["taffy:uri"]).toBe("/metadata");
					expect(res.data["taffy:ext:role"]).toBe("user");
					expect(res.data["taffy:ext:audience"]).toBe("ticket");
					expect(res.data["taffy:ext:tier"]).toBe("gold");

					var post = apiRequest(uri="/metadata", method="POST", body="{}");
					expect(post.data.role).toBe("admin");
					expect(post.data.missing).toBe("none");

					var patch = apiRequest(uri="/metadata", method="POST", headers={ "X-HTTP-Method-Override": "PATCH" }, body="{}");
					expect(patch.data["taffy:verb"]).toBe("PATCH");
					expect(patch.data["taffy:ext:role"]).toBe("archivist");
				});

				it("should pass the requested method's merged metadata to onTaffyRequest", function() {
					var res = apiRequest(uri="/metadata", headers={ "X-Echo-Taffy-Metadata": "true" });
					expect(res.status_code).toBe(200);
					expect(res.data.hook["taffy:ext:role"]).toBe("user");
					expect(res.data.hook["taffy:ext:audience"]).toBe("ticket");
					expect(res.data.hook["taffy:ext:tier"]).toBe("gold");
					expect(res.data.api.metadata["taffy:ext:role"]).toBe("admin");
					expect(res.data.api.methods.get["taffy:ext:role"]).toBe("user");

					var patch = apiRequest(uri="/metadata", method="POST", headers={ "X-Echo-Taffy-Metadata": "true", "X-HTTP-Method-Override": "PATCH" }, body="{}");
					expect(patch.data.hook["taffy:verb"]).toBe("PATCH");
					expect(patch.data.hook["taffy:ext:role"]).toBe("archivist");

					// no method handles DELETE, so the hook gets the component keys only
					var unhandled = apiRequest(uri="/metadata", method="DELETE", headers={ "X-Echo-Taffy-Metadata": "true" });
					expect(unhandled.data.hook["taffy:ext:role"]).toBe("admin");
					expect(unhandled.data.hook).notToHaveKey("taffy:verb");

					// the hook changed its argument on the first request
					var again = apiRequest(uri="/metadata", headers={ "X-Echo-Taffy-Metadata": "true" });
					expect(again.data.hook["taffy:ext:role"]).toBe("user");
				});

			});

		});

	}

}
