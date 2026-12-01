// Hidden so the dashboard and docs fixtures (tests/browser/resource-groups.spec.js) keep their resource list.
component extends="taffy.tests.fixtures.metadata.MetadataBaseResource" taffy:uri="/metadata" taffy_dashboard_hide taffy_docs_hide taffy:ext:role="admin" taffy_ext_audience="ticket" output="false" {

	function get() taffy_ext_role="user" output="false" {
		return rep(getTaffyMetadata("get"));
	}

	function post() output="false" {
		return rep({
			role: getTaffyMetadataValue("post", "taffy_ext_role"),
			missing: getTaffyMetadataValue("post", "taffy:ext:missing", "none")
		});
	}

	function archive() taffy_verb="PATCH" taffy_ext_role="archivist" output="false" {
		return rep(getTaffyMetadata("archive"));
	}

}
