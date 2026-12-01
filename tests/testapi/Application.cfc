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

	function onApplicationStart() {
		return super.onApplicationStart();
	}

	function onRequestStart(targetPath) {
		return super.onRequestStart(targetPath);
	}

}
