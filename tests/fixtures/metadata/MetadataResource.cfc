// Lucee script syntax rejects colons in function attributes, so methods use the taffy_ form.
component extends="MetadataBaseResource" taffy:uri="/tickets" taffy:docs:name="Tickets" taffy:ext:role="admin" taffy_ext_audience="ticket" taffy_ext_flag taffy:ext:both="colon" taffy_ext_both="underscore" output="false" {

	function get() taffy_ext_role="user" output="false" {
		return rep({});
	}

	function post() output="false" {
		return rep({});
	}

	function archive() taffy_verb="PATCH" taffy_ext_role="archivist" output="false" {
		return rep({});
	}

}
