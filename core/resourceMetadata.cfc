component output="false" {

	public string function getGroup(required struct metadata, required string uri) {
		for (var key in ["taffy:docs:group", "taffy_docs_group"]) {
			if (structKeyExists(arguments.metadata, key) && len(trim(arguments.metadata[key]))) {
				return trim(arguments.metadata[key]);
			}
		}
		var segment = listFirst(arguments.uri, "/");
		return len(segment) ? segment : "/";
	}

}
