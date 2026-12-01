component extends="taffy.core.api" {

	// Pass ?aliases=omit to run a separate application with DI/1's omitDirectoryAliases enabled.
	variables.omitDirectoryAliases = (url.aliases ?: "") == "omit";

	this.name = "TaffyDI1TestAPI_" & hash(getCurrentTemplatePath()) & (variables.omitDirectoryAliases ? "_omit" : "_keep");
	this.sessionManagement = false;

	variables.testApiPath = getDirectoryFromPath(getCurrentTemplatePath());
	variables.rootPath = getDirectoryFromPath(left(variables.testApiPath, len(variables.testApiPath) - 1));
	variables.rootPath = getDirectoryFromPath(left(variables.rootPath, len(variables.rootPath) - 1));

	this.mappings["/taffy"] = variables.rootPath;

	variables.framework = {
		returnExceptionsAsJson: true
	};

	function onApplicationStart() {
		variables.framework.beanFactory = new tests.di1.ioc(
			"/tests/fixtures/di1/model",
			{ omitDirectoryAliases: variables.omitDirectoryAliases }
		);
		return super.onApplicationStart();
	}

	function onRequestStart(targetPath) {
		return super.onRequestStart(targetPath);
	}

}
