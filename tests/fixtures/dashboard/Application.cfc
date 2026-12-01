component extends="taffy.core.api" {
	this.name = "TaffyDashboardBody_" & hash(getCurrentTemplatePath()) & "_" & (url.nullSupport ?: "false");
	this.sessionManagement = false;
	this.nullSupport = (url.nullSupport ?: "false") == "true";
	this.enableNullSupport = this.nullSupport;
	variables.fixturePath = getDirectoryFromPath(getCurrentTemplatePath());
	variables.rootPath = expandPath("../../../");
	this.mappings["/taffy"] = variables.rootPath;
	this.mappings["/resources"] = variables.fixturePath & "resources";
	variables.framework = {allowGoogleFonts: false, returnExceptionsAsJson: true};

	function onTaffyRequest(verb, cfc, requestArguments, mimeExt, headers, methodMetadata, matchedURI) {
		request.receivedArguments = structKeyArray(arguments.requestArguments);
		arguments.requestArguments.injected = "server";
		return true;
	}
}
