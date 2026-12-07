component extends="taffy.core.resource" taffy:uri="/widgets/{id}" {

	function get(required numeric id) {
		return rep({ "id": arguments.id });
	}

	function sampleGetResponse() {
		return { "id": "SAMPLE-WIDGET-MEMBER" };
	}

}
