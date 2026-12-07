component extends="taffy.core.resource" taffy:uri="/widgets" {

	function get() {
		return rep([{ "id": 1 }, { "id": 2 }]);
	}

	function sampleGetResponse() {
		return [{ "id": "SAMPLE-WIDGET-COLLECTION" }];
	}

}
