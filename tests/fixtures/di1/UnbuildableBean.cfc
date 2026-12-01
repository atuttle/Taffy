// A declared DI/1 bean that is not a resource; resource discovery must never build it.
component {

	function init() {
		throw(message="Resource discovery built a declared bean");
	}

}
