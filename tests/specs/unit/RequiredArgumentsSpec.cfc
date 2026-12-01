component extends="testbox.system.BaseSpec" {

	function run() {

		describe("Required argument metadata", function() {

			it("should list required arguments that have no default", function() {
				var endpoint = cacheEndpoint("MockTokenResource");
				expect(endpoint.requiredArguments.get).toBe(["id"]);
			});

			it("should leave taffy:aopbean resources to the engine", function() {
				var endpoint = cacheEndpoint("MockAopResource");
				expect(endpoint.requiredArguments.get).toBeEmpty();
			});

		});

	}

	private struct function cacheEndpoint(required string beanName) {
		var bean = createObject("component", "tests.resources." & arguments.beanName);
		var factory = { getBean: function(name) { return bean; } };
		var api = makePublic(new core.api(), "cacheBeanMetaData");
		var endpoints = api.cacheBeanMetaData(factory, arguments.beanName, { status: { skippedResources: [] } });
		var regexes = structKeyArray(endpoints);
		expect(regexes).toHaveLength(1);
		return endpoints[regexes[1]];
	}

}
