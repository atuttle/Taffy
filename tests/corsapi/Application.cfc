component extends="taffy.core.api" {

	this.name = "TaffyCorsTestAPI_" & hash(getCurrentTemplatePath());
	this.sessionManagement = false;
	variables.apiPath = getDirectoryFromPath(getCurrentTemplatePath());
	variables.testsPath = getDirectoryFromPath(left(variables.apiPath, len(variables.apiPath) - 1));
	variables.rootPath = getDirectoryFromPath(left(variables.testsPath, len(variables.testsPath) - 1));
	this.mappings["/taffy"] = variables.rootPath;
	this.mappings["/resources"] = variables.apiPath & "resources";

	variables.framework = {disableDashboard: true, returnExceptionsAsJson: true};

	// Isolate CORS configurations without changing a running fixture application's settings.
	if (structKeyExists(url, "cors")) {
		this.name &= "_cors_" & hash(url.cors);
		variables.framework.allowCrossDomain = false;
		switch (url.cors) {
			case "enabled":
				variables.framework.allowCrossDomain = true;
				break;
			case "allowlist":
				variables.framework.allowCrossDomain = "https://allowed.example; https://other.example";
				break;
			case "empty":
				variables.framework.allowCrossDomain = "";
				break;
			case "false-string":
				variables.framework.allowCrossDomain = "false";
				break;
			case "global":
				variables.framework.globalHeaders = {
					"Access-Control-Allow-Origin": "*",
					"Access-Control-Allow-Headers": "X-Global-Header"
				};
				break;
		}
	}

}
