component extends="taffy.core.api" {
	// Each value runs as its own application, so ?profileStartup=false and ?lazyLoad=true are separate cold starts.
	variables.profileStartup = !(structKeyExists(url, "profileStartup") && url.profileStartup == "false");
	variables.lazyLoad = structKeyExists(url, "lazyLoad") && url.lazyLoad == "true";
	this.name = "TaffyStartupProfile_" & hash(getCurrentTemplatePath()) & (variables.profileStartup ? "_on" : "_off") & (variables.lazyLoad ? "_lazy" : "");
	this.sessionManagement = false;
	variables.fixturePath = getDirectoryFromPath(getCurrentTemplatePath());
	this.mappings["/taffy"] = expandPath("../../../");
	this.mappings["/resources"] = variables.fixturePath & "resources";
	variables.framework = {
		allowGoogleFonts: false,
		returnExceptionsAsJson: true,
		profileStartup: variables.profileStartup,
		lazyLoad: variables.lazyLoad
	};
}
