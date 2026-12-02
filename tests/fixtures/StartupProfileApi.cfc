component extends="taffy.core.api" {

	// Loads the startup profile fixture resources, which include a deliberately slow one.
	function init(struct settings = {}) {
		variables.framework = {
			resourcesCFCPath: "tests.fixtures.startupProfile.resources",
			disableDashboard: true
		};
		structAppend(variables.framework, arguments.settings, true);
		return this;
	}

}
