// Hidden so the dashboard and docs fixtures (tests/browser/resource-groups.spec.js) keep their resource list.
component extends="taffy.core.resource" taffy:uri="/required/{id}" taffy_dashboard_hide taffy_docs_hide output="false" {

	// userId is injected by the test API's onTaffyRequest from the X-User-Id header.
	function get(required string id, required string userId) output="false" {
		return rep({ id: arguments.id, userId: arguments.userId });
	}

	function post(required string id, required string name, required string email, required string status = "draft", string note = "") output="false" {
		return rep({ id: arguments.id, name: arguments.name, email: arguments.email, status: arguments.status, note: arguments.note })
			.withStatus(201);
	}

	// A missing argument inside the resource is a server bug, not a client error.
	function put(required string id) output="false" {
		return rep({ value: requiresValue() });
	}

	private function requiresValue(required string value) output="false" {
		return arguments.value;
	}

}
