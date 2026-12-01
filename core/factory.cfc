component output="false" {

	// bean cache
	this.beans = {};
	this.transients = {};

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
		if (beanExists(arguments.beanName, false, false)) {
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

	public function getBeanList() {
		var combined = structKeyList(this.beans);
		var trans = structKeyList(this.transients);
		if (len(combined) and len(trans)) {
			combined = combined & ",";
		}
		combined = combined & trans;
		return combined;
	}

	public function beanExists(required beanName, includeTransients=true, includeExternal=false) output="false" {
		return structKeyExists(this.beans, arguments.beanName) or (arguments.includeTransients and transientExists(arguments.beanName)) or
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
		// cache all of the beans
		if (isFullReload) {
			this.beans = {};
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
				local.objBean = createObject("component", local.beanPath);
				if (isSerializerInstance(local.objBean)) {
					this.transients[local.beanName] = local.beanPath;
					local.status = "transient";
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
		// resolve dependencies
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

	/**
	 * Walks the inheritance chain to check if obj extends baseSerializer.
	 * Replaces isInstanceOf() which fails on Lucee when extends resolves
	 * to a relative path instead of a mapping-prefixed path.
	 */
	private boolean function isSerializerInstance(required any obj) output="false" {
		if (!isObject(arguments.obj)) return false;
		var meta = getMetadata(arguments.obj);
		while (structKeyExists(meta, "name")) {
			if (listLast(meta.name, ".") == "baseSerializer") return true;
			if (!structKeyExists(meta, "extends")) break;
			meta = meta.extends;
		}
		return false;
	}

	private function throwError() {
		cfthrow(attributecollection=arguments);
	}

}
