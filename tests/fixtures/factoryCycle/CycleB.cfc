component {

	// CycleB and CycleA depend on each other.
	variables.id = createUUID();

	function getId() {
		return variables.id;
	}

	function setCycleA(required cycleA) {
		variables.cycleA = arguments.cycleA;
	}

	function getCycleA() {
		return variables.cycleA;
	}

}
