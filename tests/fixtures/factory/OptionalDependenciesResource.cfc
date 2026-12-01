component extends="taffy.core.resource" taffy:uri="/optional-dependencies" {

	property name="optionalProperty";

	function setOptionalService(required optionalService) {
		variables.optionalService = arguments.optionalService;
	}

}
