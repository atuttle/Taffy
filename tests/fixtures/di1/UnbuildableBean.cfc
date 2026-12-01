// Declared with DI/1's declareBean() in alias mode, where discovery must leave it unbuilt.
component {

	function init() {
		throw(message="Resource discovery built a declared bean");
	}

}
