// A declared DI/1 bean with no Taffy URI, here a shared resource base class.
// Resource discovery must never build it.
component extends="taffy.core.resource" {

	function init() {
		throw(message="Resource discovery built a declared bean");
	}

}
