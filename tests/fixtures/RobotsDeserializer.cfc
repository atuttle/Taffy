component extends="taffy.core.nativeJsonDeserializer" output="false" {

	function getFromJson(body) output="false" taffy_mime="application/json" {
		throwError(statusCode=400, msg="Deserializer robots override fixture", headers={
			"x-robots-tag": "all",
			"X-Deserializer": "fixture"
		});
	}

}
