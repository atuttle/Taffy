component extends="taffy.core.resource" taffy:uri="/cors-custom" output="false" {

	function options() {
		return noData().withHeaders({
			"Access-Control-Allow-Origin": "*",
			"Access-Control-Allow-Headers": "X-Custom-Header"
		});
	}

	function post() {
		throw(message="CORS error fixture");
	}

}
