component extends="taffy.core.resource" taffy:uri="/echo" output="false" {

	function get() {
		return rep({message: "CORS fixture"});
	}

}
