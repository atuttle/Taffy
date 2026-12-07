component output="false" {

	// bean cache
	this.beans = {};
	this.transients = {};
	// deferred instances: path until first getBean
	this.paths = {};
	this.metaCache = {};
	this.resourceNames = {};
	// one build lock per factory: building a bean also builds its dependencies, so
	// per-bean locks could deadlock when two requests enter a dependency cycle from opposite ends
	variables.buildLockName = "taffy-factory-build-" & createUUID();

	public function init(externalBeanFactory) {
		if (!isNull(arguments.externalBeanFactory)) {
			this.externalBeanFactory = arguments.externalBeanFactory;
		}
		return this;
	}

	// Proxy to beanExists to provide similar interface to ColdSpring
	public function containsBean(beanName) {
		return beanExists(arguments.beanName);
	}

	public function transientExists(beanName) {
		return structKeyExists(this.transients, arguments.beanName);
	}

	public function getBean(beanName) {
		var b = 0;
		var meta = 0;
		if (structKeyExists(this.beans, arguments.beanName)) {
			return this.beans[arguments.beanName];
		} else if (structKeyExists(this.paths, arguments.beanName)) {
			return buildDeferredBean(arguments.beanName);
		} else if (structKeyExists(this.beans, arguments.beanName)) {
			// built by another request between the two checks above (beans are cached before they leave paths)
			return this.beans[arguments.beanName];
		} else if (transientExists(arguments.beanName)) {
			b = createObject('component', this.transients[arguments.beanName]);
			meta = getMetadata(b);
			_recurse_ResolveDependencies(b, meta);
			return b;
		} else if (externalBeanExists(arguments.beanName)) {
			return this.externalBeanFactory.getBean(arguments.beanName);
		} else {
			throwError(message="Bean name '#arguments.beanName#' not found.", type="Taffy.Factory.BeanNotFound");
		}
	}

	/**
	 * Creates a deferred bean along with any deferred beans it depends on, then caches them together.
	 * - One build runs at a time, so concurrent first requests get the same instances.
	 * - Beans in the current build are visible to each other's injection, so circular dependencies resolve.
	 * - Nothing is cached unless every injection succeeds; on failure the beans stay deferred.
	 */
	private function buildDeferredBean(required string beanName) {
		var building = {};
		var b = 0;
		var name = "";
		lock name="#variables.buildLockName#" type="exclusive" timeout="60" {
			// another request may have built it while this one waited for the lock
			if (structKeyExists(this.beans, arguments.beanName)) {
				b = this.beans[arguments.beanName];
			} else {
				b = resolveForBuild(arguments.beanName, building);
				// cache before removing from paths, so a lock-free getBean always finds the bean in one of them
				for (name in building) {
					this.beans[name] = building[name];
				}
				for (name in building) {
					structDelete(this.paths, name);
				}
			}
		}
		return b;
	}

	// getBean for injection during a build: deferred beans join the build instead of starting their own
	private function resolveForBuild(required string beanName, required struct building) {
		var b = 0;
		if (structKeyExists(this.beans, arguments.beanName)) {
			return this.beans[arguments.beanName];
		}
		if (structKeyExists(arguments.building, arguments.beanName)) {
			// circular dependency: hand back the instance that is already being built
			return arguments.building[arguments.beanName];
		}
		if (structKeyExists(this.paths, arguments.beanName)) {
			b = createObject("component", this.paths[arguments.beanName]);
			arguments.building[arguments.beanName] = b;
			_recurse_ResolveDependencies(b, getMetadata(b), "", arguments.building);
			return b;
		}
		if (transientExists(arguments.beanName)) {
			b = createObject("component", this.transients[arguments.beanName]);
			_recurse_ResolveDependencies(b, getMetadata(b), "", arguments.building);
			return b;
		}
		return getBean(arguments.beanName);
	}

	public function getBeanList() {
		var combined = structKeyList(this.beans);
		var pathKeys = structKeyList(this.paths);
		var trans = structKeyList(this.transients);
		if (len(combined) and len(pathKeys)) {
			combined = combined & ",";
		}
		combined = combined & pathKeys;
		if (len(combined) and len(trans)) {
			combined = combined & ",";
		}
		combined = combined & trans;
		return combined;
	}

	public function getResourceBeanList() {
		return structKeyList(this.resourceNames);
	}

	public function getBeanMetaData(required beanName) {
		var meta = 0;
		if (structKeyExists(this.metaCache, arguments.beanName)) {
			return this.metaCache[arguments.beanName];
		}
		if (structKeyExists(this.beans, arguments.beanName)) {
			meta = getMetadata(this.beans[arguments.beanName]);
			this.metaCache[arguments.beanName] = meta;
			return meta;
		}
		if (structKeyExists(this.paths, arguments.beanName)) {
			meta = getComponentMetadata(this.paths[arguments.beanName]);
			this.metaCache[arguments.beanName] = meta;
			return meta;
		}
		if (transientExists(arguments.beanName)) {
			// lazyLoad caches transient metadata at load. Without it, build the transient as startup always has,
			// so a serializer that fails to build or inject still fails at load.
			meta = getMetadata(getBean(arguments.beanName));
			this.metaCache[arguments.beanName] = meta;
			return meta;
		}
		if (externalBeanExists(arguments.beanName)) {
			return getMetadata(this.externalBeanFactory.getBean(arguments.beanName));
		}
		throwError(message="Bean name '#arguments.beanName#' not found.", type="Taffy.Factory.BeanNotFound");
	}

	public function beanExists(required beanName, includeTransients=true, includeExternal=false) output="false" {
		// paths first: a bean is cached before it leaves paths, so a build finishing between the checks is still found
		return structKeyExists(this.paths, arguments.beanName) or structKeyExists(this.beans, arguments.beanName) or
			(arguments.includeTransients and transientExists(arguments.beanName)) or
			(arguments.includeExternal and externalBeanExists(arguments.beanName));
	}

	private boolean function externalBeanExists(required beanName) output="false" {
		// ACF with full null support throws if isNull() reads a missing CFC member.
		return structKeyExists(this, "externalBeanFactory") and !isNull(this.externalBeanFactory)
			and this.externalBeanFactory.containsBean(arguments.beanName);
	}

	public void function loadBeansFromPath(
		required string beanPath hint="Absolute path to folder containing beans",
		string resourcesPath="resources",
		string resourcesBasePath="",
		boolean isFullReload=false,
		taffyRef={},
		boolean lazyLoad=false hint="true: read metadata now and create each bean on its first getBean (see the lazyLoad setting)"
	) output="false" {
		var local = {};
		if (isFullReload) {
			this.beans = {};
			this.transients = {};
			this.paths = {};
			this.metaCache = {};
			this.resourceNames = {};
			arguments.taffyRef.status.skippedResources = []; // empty out the array on factory reloads
			arguments.taffyRef.beanList = "";
		}
		// if the folder doesn't exist, do nothing
		if (!directoryExists(arguments.beanPath)) {
			return;
		}
		// the caller turns on startup timing by adding status.startupProfile (see profileStartup)
		local.profile = structKeyExists(arguments.taffyRef, "status") && structKeyExists(arguments.taffyRef.status, "startupProfile");
		local.profiled = {};
		// get list of beans to load
		local.beanQuery = directoryList(arguments.beanPath, true, "query", "*.cfc");
		for (var row in local.beanQuery) {
			local.beanName = filePathToBeanName(row.directory, row.name, arguments.resourcesBasePath);
			local.beanPath = filePathToBeanPath(row.directory, row.name, arguments.resourcesPath, arguments.resourcesBasePath);
			local.started = getTickCount();
			try {
				if (arguments.lazyLoad) {
					local.meta = getComponentMetadata(local.beanPath);
					this.metaCache[local.beanName] = local.meta;
				} else {
					local.objBean = createObject("component", local.beanPath);
					local.meta = getMetadata(local.objBean);
				}
				if (isSerializerMetadata(local.meta)) {
					this.transients[local.beanName] = local.beanPath;
					local.status = "transient";
				} else if (arguments.lazyLoad) {
					this.paths[local.beanName] = local.beanPath;
					if (hasTaffyUri(local.meta)) {
						this.resourceNames[local.beanName] = true;
					}
					local.status = "deferred";
				} else {
					this.beans[local.beanName] = local.objBean;
					local.status = "loaded";
				}
			} catch (any e) {
				// skip cfc's with errors, but save info about them for display in the dashboard
				local.err = {};
				local.err.resource = local.beanName;
				local.err.exception = e;
				arrayAppend(arguments.taffyRef.status.skippedResources, local.err);
				local.status = "skipped";
			}
			if (local.profile) {
				local.elapsed = getTickCount() - local.started;
				local.entry = {
					name: local.beanName,
					path: local.beanPath,
					status: local.status,
					constructMs: local.elapsed,
					dependenciesMs: 0,
					totalMs: local.elapsed,
					dependencies: []
				};
				arrayAppend(arguments.taffyRef.status.startupProfile.components, local.entry);
				// only cached beans get dependencies, so only their rows take dependency time
				if (local.status == "loaded") {
					local.profiled[local.beanName] = local.entry;
				}
			}
		}
		// resolve dependencies of the beans created above (none when lazyLoad defers them to getBean)
		for (local.b in this.beans) {
			local.bean = this.beans[local.b];
			local.beanMeta = getMetadata(local.bean);
			local.entry = structKeyExists(local.profiled, local.b) ? local.profiled[local.b] : "";
			local.started = getTickCount();
			_recurse_ResolveDependencies(local.bean, local.beanMeta, local.entry);
			if (isStruct(local.entry)) {
				local.entry.dependenciesMs = getTickCount() - local.started;
				local.entry.totalMs = local.entry.constructMs + local.entry.dependenciesMs;
			}
		}
	}

	private function filePathToBeanPath(path, filename, resourcesPath, resourcesBasePath) {
		var beanPath = "";
		if (len(resourcesBasePath) eq 0) {
			arguments.resourcesBasePath = "!@$%^&*()";
		}
		beanPath =
			resourcesPath
			& "."
			& replaceList(
				replace(path, resourcesBasePath, ""),
				"/,\",
				".,."
			)
			& "."
			& replace(
				filename,
				".cfc",
				""
			);
		beanPath = replace(beanPath, "..", ".", "ALL");
		if (left(beanPath, 1) eq ".") {
			beanPath = right(beanPath, len(beanPath)-1);
		}
		return beanPath;
	}

	private function filePathToBeanName(path, filename, basepath) {
		if (len(basepath) eq 0) {
			arguments.basePath = "!@$%^&*()";
		}
		return
			replaceList(
				replace(path, basepath, ""),
				"/,\",
				","
			)
			& replace(
				filename,
				".cfc",
				""
			);
	}

	// profileEntry is a startup profile entry to record each injection's time in, or "" to skip timing.
	// building is the in-progress build from buildDeferredBean, or "" outside a build.
	private function _recurse_ResolveDependencies(required bean, required struct metaData, profileEntry = "", building = "") {
		var local = {};
		if (structKeyExists(arguments.metaData, "functions") and isArray(arguments.metaData.functions)) {
			for (local.f = 1; local.f <= arrayLen(arguments.metaData.functions); local.f++) {
				local.fname = arguments.metaData.functions[local.f].name;
				if (len(local.fname) gt 3) {
					local.propName = right(local.fname, len(local.fname)-3);
					if (left(local.fname, 3) eq "set" and beanExists(local.propName, true, true)) {
						local.started = getTickCount();
						invoke(arguments.bean, local.fname, [resolveDependency(local.propName, arguments.building)]);
						recordDependency(arguments.profileEntry, local.propName, local.started);
					}
				}
			}
		}
		if (structKeyExists(arguments.metaData, "properties") and isArray(arguments.metaData.properties)) {
			for (local.p = 1; local.p <= arrayLen(arguments.metaData.properties); local.p++) {
				local.propName = arguments.metaData.properties[local.p].name;
				if (beanExists(local.propName, true, true)) {
					local.started = getTickCount();
					arguments.bean[local.propName] = resolveDependency(local.propName, arguments.building);
					recordDependency(arguments.profileEntry, local.propName, local.started);
				}
			}
		}
		if (structKeyExists(arguments.metaData, "extends") and isStruct(arguments.metaData.extends)) {
			_recurse_ResolveDependencies(arguments.bean, arguments.metaData.extends, arguments.profileEntry, arguments.building);
		}
	}

	private function resolveDependency(required string beanName, required building) {
		if (isStruct(arguments.building)) {
			return resolveForBuild(arguments.beanName, arguments.building);
		}
		return getBean(arguments.beanName);
	}

	private void function recordDependency(required profileEntry, required string name, required numeric started) {
		if (isStruct(arguments.profileEntry)) {
			arrayAppend(arguments.profileEntry.dependencies, { name: arguments.name, ms: getTickCount() - arguments.started });
		}
	}

	private boolean function hasTaffyUri(required struct meta) {
		return (structKeyExists(arguments.meta, "taffy_uri") and len(arguments.meta.taffy_uri))
			or (structKeyExists(arguments.meta, "taffy:uri") and len(arguments.meta["taffy:uri"]));
	}

	/**
	 * Walks metadata.extends for listLast(name,'.') == 'baseSerializer'.
	 * Replaces isInstanceOf() which fails on Lucee when extends resolves
	 * to a relative path instead of a mapping-prefixed path.
	 */
	private boolean function isSerializerMetadata(required struct meta) output="false" {
		var walk = arguments.meta;
		while (structKeyExists(walk, "name")) {
			if (listLast(walk.name, ".") == "baseSerializer") return true;
			if (!structKeyExists(walk, "extends") or !isStruct(walk.extends)) break;
			walk = walk.extends;
		}
		return false;
	}

	private function throwError() {
		cfthrow(attributecollection=arguments);
	}

}
