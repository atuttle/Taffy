component {

	variables.id = createUUID();

	function getId() {
		return variables.id;
	}

	function setSharedService(required sharedService) {
		variables.sharedService = arguments.sharedService;
	}

	function getSharedService() {
		return variables.sharedService;
	}

}
