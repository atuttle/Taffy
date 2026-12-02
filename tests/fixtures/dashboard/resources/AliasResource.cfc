// A route alias (#239): one resource served at two URIs, so the dashboard and docs show two panels.
component extends="taffy.core.resource" taffy:uri="/alias/{id},/alias" output="false" {

	function get(string id = "") output="false" {
		return noData();
	}

	function sampleGetResponse() output="false" {
		return { id: 1 };
	}

}
