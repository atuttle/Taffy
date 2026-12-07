component extends="testbox.system.BaseSpec" {

	function beforeAll() {
		variables.api = new core.api();
		makePublic(variables.api, "getBeanListFromExternalFactory");
		variables.baseURL = "http://#cgi.server_name#:#cgi.server_port#/tests/di1api/index.cfm";
	}

	private any function newFactory(required boolean omitDirectoryAliases) {
		var factory = new tests.di1.ioc(
			"/tests/fixtures/di1/model",
			{ omitDirectoryAliases: arguments.omitDirectoryAliases }
		);
		// Beans that cannot become endpoints. Discovery must not build them in either mode.
		factory.addBean("startupValue", "not a resource");
		factory.factoryBean("startupFactory", function() {
			throw(message="Resource discovery built a factory bean");
		});
		factory.declareBean("startupDeclared", "tests.fixtures.di1.UnbuildableBean");
		return factory;
	}

	private array function discoveredBeans(required any factory) {
		var beans = listToArray(lcase(variables.api.getBeanListFromExternalFactory(arguments.factory)));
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
		// names a component by the path it was first loaded through. When the Taffy repo is the
		// webroot and a request loads the base through it before the /taffy mapping, ACF calls it
		// "core.resource" and that check fails for every DI/1 bean, on main too. CI loads it
		// through the mapping, so this spec runs on every engine there.
		var adobeRenamesTaffy = !structKeyExists(server, "lucee")
			&& getComponentMetadata("taffy.core.resource").name != "taffy.core.resource";

		describe(title="DI/1 resource discovery", skip=adobeRenamesTaffy, body=function() {

			// DI/1 lists each discovered bean under its name and a directory alias
			// ("WidgetCollection" and "WidgetCollectionresource"). Taffy must use one.
			it("registers each resource once under its directory alias", function() {
				var factory = newFactory(false);
				factory.declareBean("declaredResource", "tests.fixtures.di1.DeclaredResource");
				expect(discoveredBeans(factory)).toBe(["widgetcollectionresource", "widgetmemberresource"]);
			});

			// With omitDirectoryAliases the bean name is the only entry (issue 276).
			it("registers each resource once under its bean name when directory aliases are omitted", function() {
				expect(discoveredBeans(newFactory(true))).toBe(["widgetcollection", "widgetmember"]);
			});

			it("keeps a manual alias instead of the bean name when directory aliases are omitted", function() {
				var factory = newFactory(true);
				factory.addAlias("widgets", "WidgetCollection");
				expect(discoveredBeans(factory)).toBe(["widgetmember", "widgets"]);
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

			// With DI/1 as the only bean factory, application._taffy.factory is DI/1, which has no getBeanMetaData.
			it("renders the dashboard, docs, and OpenAPI with each resource's own sample response", function() {
				for (var page in ["dashboard", "docs", "openapi"]) {
					var result = {};
					cfhttp(url="#variables.baseURL#?aliases=keep#page == "dashboard" ? "" : "&" & page#", result="result", timeout=10);
					var body = isSimpleValue(result.fileContent) ? result.fileContent : toString(result.fileContent);
					expect(val(result.statusCode)).toBe(200, "#page#: #left(body, 500)#");
					if (page != "openapi") {
						expect(body).toInclude("SAMPLE-WIDGET-COLLECTION", "#page# shows the collection sample");
						expect(body).toInclude("SAMPLE-WIDGET-MEMBER", "#page# shows the member sample");
					}
				}
			});

		});

	}

}
