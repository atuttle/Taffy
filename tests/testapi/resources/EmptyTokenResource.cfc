// Hidden so the dashboard and docs browser tests keep their resource list.
component extends="taffy.core.resource" taffy:uri="/pizza/{crust:[a-z]*}/topping/{topping:[a-z]*}" taffy_dashboard_hide taffy_docs_hide output="false" {

	function get(required string crust, required string topping) output="false" {
		return rep({ crust: arguments.crust, topping: arguments.topping });
	}

}
