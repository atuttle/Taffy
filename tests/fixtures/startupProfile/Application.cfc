component extends="taffy.core.api" {
	// Each value runs as its own application, so ?profileStartup=false is a separate cold start.
	variables.profileStartup = !(structKeyExists(url, "profileStartup") && url.profileStartup == "false");
	this.name = "TaffyStartupProfile_" & hash(getCurrentTemplatePath()) & (variables.profileStartup ? "_on" : "_off");
	this.sessionManagement = false;
	variables.fixturePath = getDirectoryFromPath(getCurrentTemplatePath());
	this.mappings["/taffy"] = expandPath("../../../");
	this.mappings["/resources"] = variables.fixturePath & "resources";
	variables.framework = {
		allowGoogleFonts: false,
		returnExceptionsAsJson: true,
		profileStartup: variables.profileStartup
	};
}
