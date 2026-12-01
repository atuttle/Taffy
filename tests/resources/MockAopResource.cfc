component extends="core.resource" taffy:uri="/aop-items/{id}" taffy:aopbean="aopItemsProxy" {

	function get(required string id) {
		return rep({ id: arguments.id });
	}

}
