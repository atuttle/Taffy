component output="false" {

	// bean cache
	this.beans = {};
	this.transients = {};
	// deferred instances: path until first getBean
	this.paths = {};
	this.metaCache = {};
	this.resourceNames = {};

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
		var beanPath = "";
		if (structKeyExists(this.beans, arguments.beanName)) {
			return this.beans[arguments.beanName];
		} else if (structKeyExists(this.paths, arguments.beanName)) {
			// resolve dependencies before caching so a failed inject is not left in this.beans
			beanPath = this.paths[arguments.beanName];
			b = createObject("component", beanPath);
			meta = getMetadata(b);
			_recurse_ResolveDependencies(b, meta);
			structDelete(this.paths, arguments.beanName);
			this.beans[arguments.beanName] = b;
			return b;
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
			meta = getComponentMetadata(this.transients[arguments.beanName]);
			this.metaCache[arguments.beanName] = meta;
			return meta;
		}
		if (externalBeanExists(arguments.beanName)) {
			return getMetadata(this.externalBeanFactory.getBean(arguments.beanName));
		}
		throwError(message="Bean name '#arguments.beanName#' not found.", type="Taffy.Factory.BeanNotFound");
	}

	public function beanExists(required beanName, includeTransients=true, includeExternal=false) output="false" {
		return structKeyExists(this.beans, arguments.beanName) or structKeyExists(this.paths, arguments.beanName) or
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
		taffyRef={}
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
		// get list of beans to load (createObject on first getBean)
		local.beanQuery = directoryList(arguments.beanPath, true, "query", "*.cfc");
		for (var row in local.beanQuery) {
			local.beanName = filePathToBeanName(row.directory, row.name, arguments.resourcesBasePath);
			local.beanPath = filePathToBeanPath(row.directory, row.name, arguments.resourcesPath, arguments.resourcesBasePath);
			local.started = getTickCount();
			try {
				local.meta = getComponentMetadata(local.beanPath);
				this.metaCache[local.beanName] = local.meta;
				if (isSerializerMetadata(local.meta)) {
					this.transients[local.beanName] = local.beanPath;
					local.status = "transient";
				} else {
					this.paths[local.beanName] = local.beanPath;
					if (hasTaffyUri(local.meta)) {
						this.resourceNames[local.beanName] = true;
					}
					local.status = "deferred";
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
				arrayAppend(arguments.taffyRef.status.startupProfile.components, {
					name: local.beanName,
					path: local.beanPath,
					status: local.status,
					constructMs: local.elapsed,
					dependenciesMs: 0,
					totalMs: local.elapsed,
					dependencies: []
				});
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

	// profileEntry is a startup profile entry to record each injection's time in, or "" to skip timing
	private function _recurse_ResolveDependencies(required bean, required struct metaData, profileEntry = "") {
		var local = {};
		if (structKeyExists(arguments.metaData, "functions") and isArray(arguments.metaData.functions)) {
			for (local.f = 1; local.f <= arrayLen(arguments.metaData.functions); local.f++) {
				local.fname = arguments.metaData.functions[local.f].name;
				if (len(local.fname) gt 3) {
					local.propName = right(local.fname, len(local.fname)-3);
					if (left(local.fname, 3) eq "set" and beanExists(local.propName, true, true)) {
						local.started = getTickCount();
						invoke(arguments.bean, local.fname, [getBean(local.propName)]);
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
					arguments.bean[local.propName] = getBean(local.propName);
					recordDependency(arguments.profileEntry, local.propName, local.started);
				}
			}
		}
		if (structKeyExists(arguments.metaData, "extends") and isStruct(arguments.metaData.extends)) {
			_recurse_ResolveDependencies(arguments.bean, arguments.metaData.extends, arguments.profileEntry);
		}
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
