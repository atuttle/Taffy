component {

	// Shared by ConsumerA and ConsumerB. Slow wiring keeps a build in progress long
	// enough for a second request to arrive while it runs.
	variables.id = createUUID();

	function getId() {
		return variables.id;
	}

	function setClock(required clock) {
		sleep(1000);
		variables.clock = arguments.clock;
	}

}
