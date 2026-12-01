// A resource registered with DI/1's declareBean(), so it has no directory alias.
// Default alias mode never discovered these on main, and must not build them now.
component extends="taffy.core.resource" taffy:uri="/declared" {

	function init() {
		throw(message="Resource discovery built a declared resource in alias mode");
	}

}
