component extends="testbox.system.BaseSpec" {

	function run() {

		describe("Factory", function() {

			beforeEach(function() {
				variables.factory = new core.factory();
			});

			describe("init()", function() {

				it("should initialize with empty bean cache", function() {
					expect(factory.beans).toBeStruct();
					expect(structIsEmpty(factory.beans)).toBeTrue();
				});

				it("should initialize with empty transients cache", function() {
					expect(factory.transients).toBeStruct();
					expect(structIsEmpty(factory.transients)).toBeTrue();
				});

				it("should return this for method chaining", function() {
					var result = factory.init();
					expect(new tests.helpers.MetadataHelper().extendsClass(result, "factory")).toBeTrue();
				});

			});

			describe("beanExists() / containsBean()", function() {

				it("should return false for non-existent bean", function() {
					expect(factory.beanExists("nonExistent")).toBeFalse();
					expect(factory.beanExists("nonExistent", true, true)).toBeFalse();
					expect(factory.containsBean("nonExistent")).toBeFalse();
				});

				it("should return true for cached bean", function() {
					factory.beans["testBean"] = { name: "test" };
					expect(factory.beanExists("testBean")).toBeTrue();
					expect(factory.containsBean("testBean")).toBeTrue();
				});

				it("containsBean should be alias for beanExists", function() {
					factory.beans["aliasTest"] = { name: "test" };
					expect(factory.containsBean("aliasTest")).toBe(factory.beanExists("aliasTest"));
				});

			});

			describe("transientExists()", function() {

				it("should return false for non-existent transient", function() {
					expect(factory.transientExists("nonExistent")).toBeFalse();
				});

				it("should return true for cached transient", function() {
					factory.transients["testTransient"] = "some.component.path";
					expect(factory.transientExists("testTransient")).toBeTrue();
				});

			});

			describe("getBean()", function() {

				it("should return cached bean if exists", function() {
					var testObj = { name: "cached bean" };
					factory.beans["testBean"] = testObj;
					var result = factory.getBean("testBean");
					expect(result.name).toBe("cached bean");
				});

				it("should throw error for non-existent bean", function() {
					expect(function() {
						factory.getBean("nonExistent");
					}).toThrow("Taffy.Factory.BeanNotFound");
				});

			});

			describe("getBeanList()", function() {

				it("should return empty string when no beans", function() {
					expect(factory.getBeanList()).toBe("");
				});

				it("should return bean names as comma-separated list", function() {
					factory.beans["bean1"] = {};
					factory.beans["bean2"] = {};
					var list = factory.getBeanList();
					expect(listLen(list)).toBe(2);
					expect(listFindNoCase(list, "bean1")).toBeGT(0);
					expect(listFindNoCase(list, "bean2")).toBeGT(0);
				});

				it("should include transients in the list", function() {
					factory.beans["bean1"] = {};
					factory.transients["transient1"] = "some.path";
					var list = factory.getBeanList();
					expect(listLen(list)).toBe(2);
					expect(listFindNoCase(list, "transient1")).toBeGT(0);
				});

			});

			describe("loadBeansFromPath()", function() {

				it("should not throw error for non-existent path", function() {
					// loadBeansFromPath should handle non-existent directories gracefully
					expect(function() {
						factory.loadBeansFromPath("/non/existent/path");
					}).notToThrow();
				});

				it("should clear beans on full reload", function() {
					factory.beans["existingBean"] = {};
					factory.paths["deferredBean"] = "some.path";
					factory.metaCache["deferredBean"] = {};
					factory.resourceNames["deferredBean"] = true;
					factory.transients["transientBean"] = "some.path";
					var taffyRef = {
						status: { skippedResources: [] },
						beanList: ""
					};
					factory.loadBeansFromPath(
						beanPath = "/non/existent/path",
						resourcesPath = "resources",
						resourcesBasePath = "",
						isFullReload = true,
						taffyRef = taffyRef
					);
					// After reload with non-existent path, caches should be cleared
					expect(structIsEmpty(factory.beans)).toBeTrue();
					expect(structIsEmpty(factory.paths)).toBeTrue();
					expect(structIsEmpty(factory.metaCache)).toBeTrue();
					expect(structIsEmpty(factory.resourceNames)).toBeTrue();
					expect(structIsEmpty(factory.transients)).toBeTrue();
				});

				it("should create and inject every bean at load by default", function() {
					var beanPath = expandPath("/tests/fixtures/factoryCycle");
					factory.loadBeansFromPath(
						beanPath = beanPath,
						resourcesPath = "tests.fixtures.factoryCycle",
						resourcesBasePath = beanPath,
						taffyRef = { status: { skippedResources: [] } }
					);

					expect(structKeyExists(factory.beans, "CycleA")).toBeTrue();
					expect(structKeyExists(factory.beans, "CycleB")).toBeTrue();
					expect(structIsEmpty(factory.paths)).toBeTrue();
					var a = factory.beans["CycleA"];
					expect(a.getCycleB().getCycleA().getId()).toBe(a.getId());
				});

				it("should register helpers without a URI and resource beans for cataloging", function() {
					var resourcesPath = expandPath("/tests/fixtures/startupProfile/resources");
					var taffyRef = { status: { skippedResources: [] } };
					factory.loadBeansFromPath(
						beanPath = resourcesPath,
						resourcesPath = "tests.fixtures.startupProfile.resources",
						resourcesBasePath = resourcesPath,
						taffyRef = taffyRef,
						lazyLoad = true
					);
					expect(factory.beanExists("CacheService")).toBeTrue();
					expect(listFindNoCase(factory.getResourceBeanList(), "CacheService")).toBe(0);
					expect(listFindNoCase(factory.getResourceBeanList(), "SlowResource")).toBeGT(0);
					expect(listFindNoCase(factory.getBeanList(), "CacheService")).toBeGT(0);
				});

			});

			describe("Deferred bean creation (lazyLoad)", function() {

				it("should defer createObject until getBean and catalog via getBeanMetaData", function() {
					var resourcesPath = expandPath("/tests/fixtures/startupProfile/resources");
					var taffyRef = { status: { skippedResources: [] } };
					factory.loadBeansFromPath(
						beanPath = resourcesPath,
						resourcesPath = "tests.fixtures.startupProfile.resources",
						resourcesBasePath = resourcesPath,
						taffyRef = taffyRef,
						lazyLoad = true
					);

					expect(structKeyExists(factory.paths, "SlowResource")).toBeTrue();
					expect(structKeyExists(factory.beans, "SlowResource")).toBeFalse();
					expect(factory.beanExists("SlowResource")).toBeTrue();
					expect(listFindNoCase(factory.getBeanList(), "SlowResource")).toBeGT(0);

					var meta = factory.getBeanMetaData("SlowResource");
					expect(structKeyExists(meta, "taffy_uri") || structKeyExists(meta, "taffy:uri")).toBeTrue();
					expect(structKeyExists(factory.beans, "SlowResource")).toBeFalse();

					// SlowResource sleeps 500ms in its body; that cost belongs to createObject, not cataloging.
					var started = getTickCount();
					var bean = factory.getBean("SlowResource");
					expect(getTickCount() - started).toBeGTE(500);
					expect(isObject(bean)).toBeTrue();
					expect(structKeyExists(factory.beans, "SlowResource")).toBeTrue();
					expect(structKeyExists(factory.paths, "SlowResource")).toBeFalse();
				});

				it("should keep serializers as transients and helpers getBean-able for DI", function() {
					var resourcesPath = expandPath("/tests/fixtures/factory");
					var taffyRef = { status: { skippedResources: [] } };
					factory.loadBeansFromPath(
						beanPath = resourcesPath,
						resourcesPath = "tests.fixtures.factory",
						resourcesBasePath = resourcesPath,
						taffyRef = taffyRef,
						lazyLoad = true
					);
					expect(factory.transientExists("EchoSerializer")).toBeTrue();
					expect(structKeyExists(factory.paths, "EchoSerializer")).toBeFalse();
					expect(factory.beanExists("OptionalDependenciesResource")).toBeTrue();
					expect(isObject(factory.getBean("OptionalDependenciesResource"))).toBeTrue();
				});

				it("should resolve circular dependencies between deferred beans", function() {
					var beanPath = expandPath("/tests/fixtures/factoryCycle");
					factory.loadBeansFromPath(
						beanPath = beanPath,
						resourcesPath = "tests.fixtures.factoryCycle",
						resourcesBasePath = beanPath,
						taffyRef = { status: { skippedResources: [] } },
						lazyLoad = true
					);

					var a = factory.getBean("CycleA");
					expect(a.getCycleB().getCycleA().getId()).toBe(a.getId());
					expect(factory.getBean("CycleB").getId()).toBe(a.getCycleB().getId());
					expect(structKeyExists(factory.paths, "CycleA")).toBeFalse();
					expect(structKeyExists(factory.paths, "CycleB")).toBeFalse();
				});

				it("should give concurrent first requests the same instances", function() {
					var beanPath = expandPath("/tests/fixtures/factoryConcurrency");
					factory.loadBeansFromPath(
						beanPath = beanPath,
						resourcesPath = "tests.fixtures.factoryConcurrency",
						resourcesBasePath = beanPath,
						taffyRef = { status: { skippedResources: [] } },
						lazyLoad = true
					);

					// ConsumerA and ConsumerB share SharedService, which takes a second to wire.
					var beans = new tests.helpers.ConcurrentGetBean().getBeans(factory, ["ConsumerA", "ConsumerB", "ConsumerA"]);
					var sharedId = factory.getBean("SharedService").getId();
					expect(beans[1].getSharedService().getId()).toBe(sharedId);
					expect(beans[2].getSharedService().getId()).toBe(sharedId);
					expect(beans[3].getId()).toBe(beans[1].getId());
					expect(factory.getBean("ConsumerA").getId()).toBe(beans[1].getId());
				});

				it("should leave a failed build deferred, with none of its beans cached", function() {
					var beanPath = expandPath("/tests/fixtures/factoryFailedBuild");
					factory.loadBeansFromPath(
						beanPath = beanPath,
						resourcesPath = "tests.fixtures.factoryFailedBuild",
						resourcesBasePath = beanPath,
						taffyRef = { status: { skippedResources: [] } },
						lazyLoad = true
					);

					expect(function() {
						factory.getBean("FailingConsumer");
					}).toThrow("Taffy.Test.InjectionFailure");
					expect(structKeyExists(factory.beans, "FailingConsumer")).toBeFalse();
					expect(structKeyExists(factory.beans, "GoodService")).toBeFalse();
					expect(structKeyExists(factory.paths, "FailingConsumer")).toBeTrue();
					expect(structKeyExists(factory.paths, "GoodService")).toBeTrue();
					// still deferred, so the next request tries again
					expect(function() {
						factory.getBean("FailingConsumer");
					}).toThrow("Taffy.Test.InjectionFailure");
				});

			});

			describe("External bean factory integration", function() {

				it("should accept external bean factory in init", function() {
					var mockExternalFactory = {
						containsBean: function(beanName) { return beanName == "externalBean"; },
						getBean: function(beanName) { return { name: "external" }; }
					};
					factory.init(mockExternalFactory);
					expect(structKeyExists(factory, "externalBeanFactory")).toBeTrue();
				});

				it("should check external factory for beans when configured", function() {
					var mockExternalFactory = {
						containsBean: function(beanName) { return beanName == "externalBean"; },
						getBean: function(beanName) { return { name: "from external", source: "external" }; }
					};
					factory.init(mockExternalFactory);

					// beanExists with includeExternal=true should find external beans
					expect(factory.beanExists("externalBean", true, true)).toBeTrue();
					expect(factory.getBean("externalBean").source).toBe("external");
				});

			});

			describe(title="With full null support", body=function() {

				beforeEach(function() {
					variables.originalNullSupport = getApplicationSettings().nullSupport;
					// Pass Lucee-only attributes dynamically so ACF can compile this spec.
					cfapplication(attributeCollection={ action: "update", nullSupport: true });
					variables.factory = new core.factory();
				});

				afterEach(function() {
					cfapplication(attributeCollection={ action: "update", nullSupport: variables.originalNullSupport });
				});

				it("should leave an omitted external factory unconfigured", function() {
					expect(structKeyExists(factory, "externalBeanFactory")).toBeFalse();
					expect(factory.beanExists("missing", true, true)).toBeFalse();
				});

				it("should leave an explicitly null external factory unconfigured", function() {
					factory = new core.factory(javaCast("null", ""));
					expect(structKeyExists(factory, "externalBeanFactory")).toBeFalse();
					expect(factory.beanExists("missing", true, true)).toBeFalse();
				});

				it("should ignore a null external factory during lookup", function() {
					factory.externalBeanFactory = javaCast("null", "");
					expect(structKeyExists(factory, "externalBeanFactory")).toBeTrue();
					expect(factory.beanExists("missing", true, true)).toBeFalse();
					expect(function() {
						factory.getBean("missing");
					}).toThrow("Taffy.Factory.BeanNotFound");
				});

				it("should load resources with optional setters and properties without an external factory", function() {
					var resourcesPath = expandPath("/tests/fixtures/factory");
					var taffyRef = { status: { skippedResources: [] } };
					factory.loadBeansFromPath(
						beanPath=resourcesPath,
						resourcesPath="tests.fixtures.factory",
						resourcesBasePath=resourcesPath,
						taffyRef=taffyRef
					);
					expect(factory.beanExists("OptionalDependenciesResource")).toBeTrue();
					expect(arrayLen(taffyRef.status.skippedResources)).toBe(0);
				});

				it("should still retrieve beans from a configured external factory", function() {
					factory.init({
						containsBean: function(beanName) { return beanName == "externalBean"; },
						getBean: function(beanName) { return { source: "external" }; }
					});
					expect(factory.beanExists("externalBean", true, true)).toBeTrue();
					expect(factory.getBean("externalBean").source).toBe("external");
					expect(factory.beanExists("missing", true, true)).toBeFalse();
				});

			}, skip=!structKeyExists(server, "lucee"));

		});

	}

}
