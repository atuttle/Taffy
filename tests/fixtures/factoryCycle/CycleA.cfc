component {

	// CycleA and CycleB depend on each other.
	variables.id = createUUID();

	function getId() {
		return variables.id;
	}

	function setCycleB(required cycleB) {
		variables.cycleB = arguments.cycleB;
	}

	function getCycleB() {
		return variables.cycleB;
	}

}
