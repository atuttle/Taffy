component extends="testbox.system.BaseSpec" {

	function beforeAll() {
		variables.api = new core.api();
		makePublic(variables.api, "getBeanListFromExternalFactory");
		variables.baseURL = "http://#cgi.server_name#:#cgi.server_port#/tests/di1api/index.cfm";
	}

	private array function discoveredBeans(required boolean omitDirectoryAliases) {
		var factory = new tests.di1.ioc(
			"/tests/fixtures/di1/model",
			{ omitDirectoryAliases: arguments.omitDirectoryAliases }
		);
		var beans = listToArray(lcase(variables.api.getBeanListFromExternalFactory(factory)));
		arraySort(beans, "text");
		return beans;
	}

	private struct function apiGet(required string aliases, required string uri) {
		var result = {};
		cfhttp(url="#variables.baseURL#?aliases=#arguments.aliases#&endpoint=#arguments.uri#", result="result", timeout=10) {
			cfhttpparam(type="header", name="Accept", value="application/json");
		}
		var body = result.fileContent;
		if (!isSimpleValue(body)) {
			body = toString(body);
		}
		return { status: val(result.statusCode), body: trim(body) };
	}

	function run() {

		// Taffy keeps a DI/1 bean when isInstanceOf(bean, "taffy.core.resource") is true. Adobe CF
		// names components by their webroot path, so when the Taffy repo itself is the webroot
		// (as in CI) it calls the base "core.resource" and that check fails before discovery starts.
		var resourceNameResolves = getComponentMetadata("taffy.core.resource").name == "taffy.core.resource";

		describe(title="DI/1 resource discovery", skip=!resourceNameResolves, body=function() {

			// DI/1 lists each discovered bean under its name and a directory alias
			// ("WidgetCollection" and "WidgetCollectionresource"). Taffy must use one.
			it("registers each resource once under its directory alias", function() {
				expect(discoveredBeans(false)).toBe(["widgetcollectionresource", "widgetmemberresource"]);
			});

			// With omitDirectoryAliases the bean name is the only entry (issue 276).
			it("registers each resource once under its bean name when directory aliases are omitted", function() {
				expect(discoveredBeans(true)).toBe(["widgetcollection", "widgetmember"]);
			});

			it("serves the discovered resources with and without directory aliases", function() {
				for (var aliases in ["keep", "omit"]) {
					var collection = apiGet(aliases, "/widgets");
					expect(collection.status).toBe(200, "GET /widgets (aliases=#aliases#): #left(collection.body, 500)#");
					expect(deserializeJSON(collection.body)).toHaveLength(2);

					var member = apiGet(aliases, "/widgets/42");
					expect(member.status).toBe(200, "GET /widgets/42 (aliases=#aliases#): #left(member.body, 500)#");
					expect(deserializeJSON(member.body).id).toBe(42);
				}
			});

		});

	}

}
