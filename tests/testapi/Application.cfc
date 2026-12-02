component extends="taffy.core.api" {

	this.name = "TaffyE2ETestAPI_" & hash(getCurrentTemplatePath());
	this.sessionManagement = false;

	variables.testApiPath = getDirectoryFromPath(getCurrentTemplatePath());
	variables.rootPath = getDirectoryFromPath(left(variables.testApiPath, len(variables.testApiPath) - 1));
	variables.rootPath = getDirectoryFromPath(left(variables.rootPath, len(variables.rootPath) - 1));

	this.mappings["/taffy"] = variables.rootPath;
	this.mappings["/resources"] = variables.testApiPath & "resources";

	variables.framework = {
		disableDashboard: false,
		allowGoogleFonts: false,
		disabledDashboardRedirect: "",
		returnExceptionsAsJson: true
	};

	// Isolate robots-policy configurations without changing a running fixture app.
	if (structKeyExists(url, "robotsConfig")) {
		this.name &= "_robots_" & hash(url.robotsConfig);
		switch (url.robotsConfig) {
			case "disabled":
				variables.framework.robotsTag = "";
				break;
			case "custom":
				variables.framework.robotsTag = "noindex, nofollow";
				break;
			case "global":
				variables.framework.globalHeaders = {"x-robots-tag": "all, nofollow"};
				break;
			case "caseSensitive":
				variables.framework.globalHeaders = structNew("casesensitive");
				variables.framework.globalHeaders["x-robots-tag"] = "all";
				break;
			case "otherHeaders":
				variables.framework.globalHeaders = {"X-Test-Header": "present"};
				break;
			case "deserializer":
				variables.framework.deserializer = "tests.fixtures.RobotsDeserializer";
				break;
		}
	}

	// Separate fixture applications let browser tests exercise real configured defaults.
	if (structKeyExists(url, "defaultView")) {
		this.name &= "_" & hash(url.defaultView);
		variables.framework.defaultResourceView = url.defaultView == "structured" ? {mode: "group"} : url.defaultView;
	}

	if (structKeyExists(url, "nullSupport")) {
		this.name &= "_nullSupport";
		this.nullSupport = true; // Lucee
		this.enableNullSupport = true; // ACF
	}

	function onApplicationStart() {
		return super.onApplicationStart();
	}

	function onRequestStart(targetPath) {
		return super.onRequestStart(targetPath);
	}

	// Simulates auth middleware that injects the caller's identity as a resource argument.
	function onTaffyRequest(verb, cfc, requestArguments, mimeExt, headers, methodMetadata, matchedURI, taffyMetadata) {
		if (structKeyExists(arguments.headers, "X-Echo-Taffy-Metadata")) {
			var hookMetadata = duplicate(arguments.taffyMetadata);
			// changing the argument must not leak into later requests
			arguments.taffyMetadata["taffy:ext:role"] = "changed by hook";
			return rep({ hook: hookMetadata, api: getTaffyMetadata(arguments.cfc) });
		}
		if (structKeyExists(arguments.headers, "X-User-Id")) {
			arguments.requestArguments.userId = arguments.headers["X-User-Id"];
		}
		return true;
	}

	function validCacheExists(cacheKey) {
		return structKeyExists(request._taffyRequest.headers, "X-Test-Cache-Hit");
	}

	function getCachedResponse(cacheKey) {
		return rep({ cached: true });
	}

	function onTaffyMissingArguments(verb, cfc, requestArguments, mimeExt, headers, methodMetadata, matchedURI, missingArguments) {
		if (structKeyExists(arguments.headers, "X-Custom-Missing-Arguments")) {
			return rep({ missing: arguments.missingArguments }).withStatus(422, "Unprocessable Entity");
		}
		return super.onTaffyMissingArguments(argumentCollection = arguments);
	}

}
