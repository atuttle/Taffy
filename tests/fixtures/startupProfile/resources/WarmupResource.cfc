component extends="taffy.core.resource" taffy_uri="/warmup" {

	// Cheap to build, but injecting CacheService runs slow warm-up work.
	function setCacheService(required cacheService) {
		arguments.cacheService.warmUp();
		variables.cacheService = arguments.cacheService;
	}

	function get() {
		return rep({ resource: "warmup" });
	}

}
