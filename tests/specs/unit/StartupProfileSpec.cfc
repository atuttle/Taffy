component extends="testbox.system.BaseSpec" {

	function beforeAll() {
		if (structKeyExists(application, "_taffy")) {
			variables.savedTaffy = duplicate(application._taffy);
		}
		variables.isLucee = structKeyExists(server, "lucee");
	}

	function afterAll() {
		if (structKeyExists(variables, "savedTaffy")) {
			application._taffy = variables.savedTaffy;
		}
	}

	function run() {

		describe("Startup profile", function() {

			it("is off by default and startup still registers the same resources", function() {
				new tests.fixtures.StartupProfileApi().onApplicationStart();

				expect(application._taffy.status).notToHaveKey("startupProfile");
				for (var beanName in ["SlowResource", "WarmupResource", "CacheService"]) {
					expect(application._taffy.factory.containsBean(beanName)).toBeTrue();
				}
				if (variables.isLucee) {
					// Lucee runs the CFC body during getComponentMetadata, so BrokenResource is skipped at load.
					expect(arrayLen(application._taffy.status.skippedResources)).toBe(1);
					expect(application._taffy.status.skippedResources[1].resource).toBe("BrokenResource");
					expect(structCount(application._taffy.endpoints)).toBe(2);
				} else {
					// Adobe metadata does not run the body, so BrokenResource stays deferred until getBean.
					expect(arrayLen(application._taffy.status.skippedResources)).toBe(0);
					expect(structCount(application._taffy.endpoints)).toBe(3);
				}
			});

			it("times each component's metadata lookup; DI waits until getBean", function() {
				new tests.fixtures.StartupProfileApi({ profileStartup: true }).onApplicationStart();
				var profile = application._taffy.status.startupProfile;
				var byName = {};
				for (var component in profile.components) {
					byName[component.name] = component;
				}

				expect(byName).toHaveKey("SlowResource");
				expect(byName).toHaveKey("WarmupResource");
				expect(byName).toHaveKey("CacheService");
				expect(byName).toHaveKey("BrokenResource");
				expect(arrayLen(profile.components)).toBe(4);

				expect(byName.SlowResource.path).toBe("tests.fixtures.startupProfile.resources.SlowResource");
				expect(isDate(profile.startedAt)).toBeTrue();

				expect(byName.WarmupResource.status).toBe("deferred");
				expect(byName.WarmupResource.dependenciesMs).toBe(0);
				expect(arrayLen(byName.WarmupResource.dependencies)).toBe(0);

				expect(byName.SlowResource.status).toBe("deferred");
				if (variables.isLucee) {
					// Lucee may run the CFC body during getComponentMetadata.
					expect(byName.SlowResource.constructMs).toBeGTE(500);
					expect(byName.BrokenResource.status).toBe("skipped");
					expect(byName.BrokenResource.constructMs).toBeGTE(100);
					expect(application._taffy.status.skippedResources[1].resource).toBe("BrokenResource");
					expect(profile.components[1].name).toBe("SlowResource");
				} else {
					// Adobe metadata does not run the body; BrokenResource stays deferred until getBean.
					expect(byName.BrokenResource.status).toBe("deferred");
				}

				var started = getTickCount();
				application._taffy.factory.getBean("WarmupResource");
				expect(getTickCount() - started).toBeGTE(250);
			});

			it("starts a fresh profile on reload instead of adding to the last one", function() {
				var api = new tests.fixtures.StartupProfileApi({ profileStartup: true });
				api.onApplicationStart();
				var first = application._taffy.status.startupProfile;
				first.fromFirstStart = true;

				api.onApplicationStart();
				var second = application._taffy.status.startupProfile;

				expect(second).notToHaveKey("fromFirstStart");
				expect(arrayLen(second.components)).toBe(4);
			});

			it("catalogs endpoint metadata without createObject so a deferred thrower cannot break the dashboard", function() {
				new tests.fixtures.StartupProfileApi({ profileStartup: true }).onApplicationStart();
				var factory = application._taffy.factory;

				for (var regex in application._taffy.endpoints) {
					var beanName = application._taffy.endpoints[regex].beanName;
					var meta = factory.getBeanMetaData(beanName);
					expect(structKeyExists(meta, "taffy_uri") || structKeyExists(meta, "taffy:uri")).toBeTrue();
					expect(structKeyExists(factory.beans, beanName)).toBeFalse();
				}

				if (!variables.isLucee) {
					expect(structKeyExists(factory.paths, "BrokenResource")).toBeTrue();
					expect(function() {
						factory.getBean("BrokenResource");
					}).toThrow();
					expect(structKeyExists(factory.beans, "BrokenResource")).toBeFalse();
				}
			});

		});

	}

}
