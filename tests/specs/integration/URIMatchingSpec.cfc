component extends="testbox.system.BaseSpec" {

	function beforeAll() {
		// Initialize application scope with minimal settings required by resource.cfc
		application._taffy = {
			settings: {
				serializer: "core.nativeJsonSerializer",
				noDataSends204NoContent: false
			},
			factory: new core.factory(),
			compat: {
				queryToArray: "missing",
				queryToStruct: "missing"
			}
		};
		// Create a mock API instance for testing URI methods
		variables.api = new core.api();
	}

	function run() {

		describe("URI Matching", function() {

			describe("convertURItoRegex()", function() {

				it("should convert simple static URI to regex", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/users");
					expect(result).toBeStruct();
					expect(result).toHaveKey("uriRegex");
					expect(result).toHaveKey("tokens");
					expect(result.tokens).toBeArray();
					expect(arrayLen(result.tokens)).toBe(0);
				});

				it("should extract single token from URI", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/users/{id}");
					expect(arrayLen(result.tokens)).toBe(1);
					expect(result.tokens[1]).toBe("id");
				});

				it("should extract multiple tokens from URI", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/users/{userId}/orders/{orderId}");
					expect(arrayLen(result.tokens)).toBe(2);
					expect(result.tokens[1]).toBe("userId");
					expect(result.tokens[2]).toBe("orderId");
				});

				it("should handle mixed static and token segments", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/api/v1/users/{id}/profile");
					expect(arrayLen(result.tokens)).toBe(1);
					expect(result.tokens[1]).toBe("id");
				});

				it("should generate regex that matches expected URIs", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/items/{id}");
					var regex = result.uriRegex;

					// Should match /items/123
					expect(reFindNoCase(regex, "/items/123")).toBeGT(0);
					// Should match /items/abc
					expect(reFindNoCase(regex, "/items/abc")).toBeGT(0);
					// Should match with format extension
					expect(reFindNoCase(regex, "/items/123.json")).toBeGT(0);
				});

				it("should support custom regex patterns in tokens", function() {
					// Taffy supports {tokenName:regex} syntax
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/users/{id:[0-9]+}");
					expect(result.tokens[1]).toBe("id");
					// The regex should only match numeric IDs
					var regex = result.uriRegex;
					expect(reFindNoCase(regex, "/users/123")).toBeGT(0);
				});

			});

			describe("URI regex matching", function() {

				it("should match exact static path", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/simple");
					expect(reFindNoCase(result.uriRegex, "/simple")).toBeGT(0);
				});

				it("should match path with trailing slash", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/simple");
					expect(reFindNoCase(result.uriRegex, "/simple/")).toBeGT(0);
				});

				it("should match path with format extension", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/items/{id}");
					expect(reFindNoCase(result.uriRegex, "/items/123.json")).toBeGT(0);
					expect(reFindNoCase(result.uriRegex, "/items/abc.xml")).toBeGT(0);
				});

				it("should not match unrelated paths", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/users/{id}");
					expect(reFindNoCase(result.uriRegex, "/items/123")).toBe(0);
				});

				it("should handle deeply nested URIs", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/api/v1/users/{userId}/orders/{orderId}/items/{itemId}");
					expect(arrayLen(result.tokens)).toBe(3);
					expect(reFindNoCase(result.uriRegex, "/api/v1/users/1/orders/2/items/3")).toBeGT(0);
				});

			});

			describe("Token value extraction", function() {

				it("should extract token values from matched URI", function() {
					var uriConfig = makePublic(api, "convertURItoRegex").convertURItoRegex("/users/{id}");
					var matchResult = makePublic(api, "reFindNoSuck").reFindNoSuck(uriConfig.uriRegex, "/users/123");
					expect(matchResult).toBeArray();
					expect(arrayLen(matchResult)).toBeGTE(1);
					expect(matchResult[1]).toBe("123");
				});

				it("should extract multiple token values", function() {
					var uriConfig = makePublic(api, "convertURItoRegex").convertURItoRegex("/users/{userId}/orders/{orderId}");
					var matchResult = makePublic(api, "reFindNoSuck").reFindNoSuck(uriConfig.uriRegex, "/users/42/orders/99");
					expect(arrayLen(matchResult)).toBeGTE(2);
					expect(matchResult[1]).toBe("42");
					expect(matchResult[2]).toBe("99");
				});

			});

			describe("buildRequestArguments()", function() {

				it("should pass an empty string for an empty token its pattern allows", function() {
					var args = buildArgs("/pizza/{topping:[a-z]*}", "/pizza/");
					expect(args.topping).toBe("");
					expect(args).notToHaveKey("_taffy_mime");
				});

				it("should keep later tokens in place when a middle token is empty", function() {
					var args = buildArgs("/pizza/{crust:[a-z]*}/topping/{topping}", "/pizza//topping/olives");
					expect(args.crust).toBe("");
					expect(args.topping).toBe("olives");
					expect(args).notToHaveKey("_taffy_mime");
				});

				it("should read a format suffix after an empty token as the format", function() {
					var args = buildArgs("/pizza/{crust:[a-z]*}/topping/{topping}", "/pizza//topping/olives.json");
					expect(args.crust).toBe("");
					expect(args.topping).toBe("olives");
					expect(args._taffy_mime).toBe("json");

					args = buildArgs("/pizza/{topping:[a-z]*}", "/pizza/.json");
					expect(args.topping).toBe("");
					expect(args._taffy_mime).toBe(".json");
				});

				it("should leave default tokens and format suffixes unchanged", function() {
					var args = buildArgs("/pizza/{topping}", "/pizza/pepperoni.json");
					expect(args.topping).toBe("pepperoni");
					expect(args._taffy_mime).toBe("json");

					args = buildArgs("/pizza/{topping}", "/pizza/pepperoni");
					expect(args.topping).toBe("pepperoni");
					expect(args).notToHaveKey("_taffy_mime");
				});

				it("should not match an empty default token", function() {
					var result = makePublic(api, "convertURItoRegex").convertURItoRegex("/pizza/{topping}");
					expect(reFindNoCase(result.uriRegex, "/pizza/")).toBe(0);
				});

			});

			describe("sortURIMatchOrder()", function() {

				it("should sort URIs for proper matching order", function() {
					var endpoints = {
						"^/users/([^\/]+)": { srcUri: "/users/{id}" },
						"^/users": { srcUri: "/users" },
						"^/users/([^\/]+)/profile": { srcUri: "/users/{id}/profile" }
					};
					var result = makePublic(api, "sortURIMatchOrder").sortURIMatchOrder(endpoints);
					expect(result).toBeArray();
					// More specific patterns should be sorted appropriately
					expect(arrayLen(result)).toBe(3);
				});

			});

		});

	}

	private struct function buildArgs(required string uri, required string requestedURI) {
		var endpoint = makePublic(api, "convertURItoRegex").convertURItoRegex(arguments.uri);
		return makePublic(api, "buildRequestArguments").buildRequestArguments(endpoint.uriRegex, endpoint.tokens, arguments.requestedURI, "", {});
	}

}
