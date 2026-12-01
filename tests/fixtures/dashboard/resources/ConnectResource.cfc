// URI token arguments are required in the dashboard and docs even without `required` (issue #308).
component extends="taffy.core.resource" taffy:uri="/connect/{os}/{ID:[0-9]+},/connect/{os}" output="false" {

	function get(string os, string id, string jsonData, string appId = "web") output="false" {
		return noData();
	}

	function put(string OS, string id taffy_docs_hide="true" taffy_dashboard_hide="true", string note) output="false" {
		return noData();
	}

}
