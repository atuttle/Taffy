component extends="taffy.core.baseSerializer" {

	function getAsJson() taffy_mime="application/json" taffy_default="true" {
		return serializeJSON(variables.data);
	}

}
