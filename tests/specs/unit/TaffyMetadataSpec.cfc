component extends="testbox.system.BaseSpec" {

	function beforeAll() {
		variables.reader = new core.resourceMetadata();
		variables.resource = new tests.fixtures.metadata.MetadataResource();
	}

	function run() {

		describe("Taffy metadata", function() {

			describe("reading annotations", function() {

				it("names both annotation forms in colon form and inherits parent component keys", function() {
					var metadata = reader.getTaffyMetadata(getMetadata(resource)).metadata;
					expect(sortedKeys(metadata)).toBe([
						"taffy:docs:name",
						"taffy:ext:audience",
						"taffy:ext:auth",
						"taffy:ext:both",
						"taffy:ext:flag",
						"taffy:ext:role",
						"taffy:ext:tier",
						"taffy:uri"
					]);
					expect(metadata["taffy:uri"]).toBe("/tickets");
					expect(metadata["taffy:ext:role"]).toBe("admin");
					// the resource's own taffy_ value overrides the parent's taffy: value
					expect(metadata["taffy:ext:audience"]).toBe("ticket");
					expect(metadata["taffy:ext:auth"]).toBe("true");
					expect(metadata["taffy:ext:tier"]).toBe("gold");
					// a key without a value is kept; engines differ on its value ("" or true)
					expect(metadata).toHaveKey("taffy:ext:flag");
				});

				it("prefers the colon form when one element sets both forms", function() {
					var metadata = reader.getTaffyMetadata(getMetadata(resource)).metadata;
					expect(metadata["taffy:ext:both"]).toBe("colon");
				});

				it("keeps each method's own keys by method name", function() {
					var methods = reader.getTaffyMetadata(getMetadata(resource)).methods;
					expect(sortedKeys(methods)).toBe(["archive", "get", "post"]);
					expect(methods.get).toBe({"taffy:ext:role": "user"});
					expect(methods.post).toBe({});
					expect(methods.archive["taffy:verb"]).toBe("PATCH");
					expect(methods.archive["taffy:ext:role"]).toBe("archivist");
				});

				it("reads colon-form method keys from tag-based components", function() {
					var taffyMetadata = reader.getTaffyMetadata(getMetadata(new tests.fixtures.metadata.TagMetadataResource()));
					expect(taffyMetadata.metadata["taffy:ext:role"]).toBe("admin");
					expect(taffyMetadata.methods.get).toBe({"taffy:ext:role": "user"});
				});

			});

			describe("startup cache", function() {

				it("caches the metadata on each endpoint alongside the verb mapping", function() {
					var endpoint = cacheEndpoint("tests.fixtures.metadata.MetadataResource", "metadataResource");
					expect(endpoint.methods.PATCH).toBe("archive");
					expect(endpoint.taffyMetadata).toBe(reader.getTaffyMetadata(getMetadata(resource)));
				});

			});

			describe("resource helpers", function() {

				it("returns the component keys without a method", function() {
					expect(resource.getTaffyMetadata()).toBe(reader.getTaffyMetadata(getMetadata(resource)).metadata);
				});

				it("lets method keys override component keys", function() {
					var metadata = resource.getTaffyMetadata("get");
					expect(metadata["taffy:ext:role"]).toBe("user");
					expect(metadata["taffy:ext:audience"]).toBe("ticket");
					expect(metadata["taffy:ext:auth"]).toBe("true");
					expect(resource.getTaffyMetadata("post")["taffy:ext:role"]).toBe("admin");
				});

				it("looks up verb-mapped methods by method name", function() {
					var metadata = resource.getTaffyMetadata("archive");
					expect(metadata["taffy:verb"]).toBe("PATCH");
					expect(metadata["taffy:ext:role"]).toBe("archivist");
				});

				it("returns only the method's keys when merged is false", function() {
					expect(resource.getTaffyMetadata("get", false)).toBe({"taffy:ext:role": "user"});
					expect(resource.getTaffyMetadata("post", false)).toBe({});
				});

				it("treats an undeclared method as having no keys of its own", function() {
					expect(resource.getTaffyMetadata("nope")).toBe(resource.getTaffyMetadata());
					expect(resource.getTaffyMetadata("nope", false)).toBe({});
				});

				it("looks up one value by either key form, with a default", function() {
					expect(resource.getTaffyMetadataValue("get", "taffy:ext:role")).toBe("user");
					expect(resource.getTaffyMetadataValue("post", "taffy:ext:role")).toBe("admin");
					expect(resource.getTaffyMetadataValue("post", "taffy_ext_role")).toBe("admin");
					expect(resource.getTaffyMetadataValue("post", "TAFFY:EXT:ROLE")).toBe("admin");
					expect(resource.getTaffyMetadataValue("post", "taffy:ext:undefined")).toBe("");
					expect(resource.getTaffyMetadataValue("post", "taffy:ext:undefined", "none")).toBe("none");
				});

				it("returns copies that callers can change safely", function() {
					for (var copy in [resource.getTaffyMetadata(), resource.getTaffyMetadata("get"), resource.getTaffyMetadata("get", false)]) {
						copy["taffy:ext:role"] = "changed";
					}
					expect(resource.getTaffyMetadataValue("", "taffy:ext:role")).toBe("admin");
					expect(resource.getTaffyMetadataValue("get", "taffy:ext:role")).toBe("user");
					expect(resource.getTaffyMetadata("get", false)["taffy:ext:role"]).toBe("user");
				});

			});

			describe("api.getTaffyMetadata()", function() {

				beforeEach(function() {
					variables.savedTaffy = application._taffy;
					application._taffy = structCopy(variables.savedTaffy);
					application._taffy.endpoints = {};
					structAppend(application._taffy.endpoints, cacheEndpoints("tests.fixtures.metadata.MetadataResource", "metadataResource"));
					structAppend(application._taffy.endpoints, cacheEndpoints("tests.resources.MockAopResource", "MockAopResource"));
				});

				afterEach(function() {
					application._taffy = variables.savedTaffy;
				});

				it("returns component and method keys for a bean name", function() {
					expect(new core.api().getTaffyMetadata("metadataResource")).toBe(reader.getTaffyMetadata(getMetadata(resource)));
				});

				it("finds taffy:aopbean resources by the name onTaffyRequest receives", function() {
					var taffyMetadata = new core.api().getTaffyMetadata("aopItemsProxy");
					expect(taffyMetadata.metadata["taffy:aopbean"]).toBe("aopItemsProxy");
				});

				it("returns a copy that callers can change safely", function() {
					var api = new core.api();
					var copy = api.getTaffyMetadata("metadataResource");
					copy.methods.get["taffy:ext:role"] = "changed";
					expect(api.getTaffyMetadata("metadataResource").methods.get["taffy:ext:role"]).toBe("user");
				});

				it("returns no keys for endpoints cached before an in-place upgrade", function() {
					for (var regex in application._taffy.endpoints) {
						structDelete(application._taffy.endpoints[regex], "taffyMetadata");
					}
					expect(new core.api().getTaffyMetadata("metadataResource")).toBe({ "metadata": {}, "methods": {} });
				});

				it("throws for an unknown bean name", function() {
					var errorCode = "";
					try {
						new core.api().getTaffyMetadata("noSuchResource");
					} catch (any e) {
						errorCode = e.errorCode;
					}
					expect(errorCode).toBe("taffy.resources.UnknownResource");
				});

				it("compares bean names as text, so yes doesn't match true", function() {
					structAppend(application._taffy.endpoints, cacheEndpoints("tests.resources.MockSimpleResource", "yes"));
					var errorCode = "";
					try {
						new core.api().getTaffyMetadata("true");
					} catch (any e) {
						errorCode = e.errorCode;
					}
					expect(errorCode).toBe("taffy.resources.UnknownResource");
				});

			});

		});

	}

	private struct function cacheEndpoints(required string cfcPath, required string beanName) {
		var bean = createObject("component", arguments.cfcPath);
		var factory = { getBean: function(name) { return bean; } };
		var api = makePublic(new core.api(), "cacheBeanMetaData");
		return api.cacheBeanMetaData(factory, arguments.beanName, { status: { skippedResources: [] } });
	}

	private struct function cacheEndpoint(required string cfcPath, required string beanName) {
		var endpoints = cacheEndpoints(arguments.cfcPath, arguments.beanName);
		var regexes = structKeyArray(endpoints);
		expect(regexes).toHaveLength(1);
		return endpoints[regexes[1]];
	}

	private array function sortedKeys(required struct data) {
		var keys = [];
		for (var key in arguments.data) {
			arrayAppend(keys, lcase(key));
		}
		arraySort(keys, "text");
		return keys;
	}

}
