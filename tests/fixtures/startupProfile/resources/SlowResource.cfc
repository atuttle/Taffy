component extends="taffy.core.resource" taffy_uri="/slow" {

	// Deliberately slow to build, so the startup profile should rank it first.
	sleep(500);

	function get() {
		return rep({ resource: "slow" });
	}

}
