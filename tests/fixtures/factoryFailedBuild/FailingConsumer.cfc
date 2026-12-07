component {

	// GoodService is built for this injection, then the injection fails.
	function setGoodService(required goodService) {
		throw(message="GoodService injection failed", type="Taffy.Test.InjectionFailure");
	}

}
