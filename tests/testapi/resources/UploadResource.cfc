component extends="taffy.core.resource" taffy:uri="/upload/{id}" taffy_dashboard_hide="true" taffy_docs_hide="true" output="false" {

	function post(required string id, string title = "", string upload = "") output="false" {
		return describeUpload("POST", arguments);
	}

	function put(required string id, string title = "", string upload = "") output="false" {
		return describeUpload("PUT", arguments);
	}

	private function describeUpload(required string method, required struct args) output="false" {
		// this fixture reads whatever path it is given, so only answer the local test runner
		if (!listFind("127.0.0.1,0:0:0:0:0:0:0:1,::1", cgi.remote_addr)) {
			return noData().withStatus(403);
		}
		var result = {
			method: arguments.method,
			id: arguments.args.id,
			title: arguments.args.title,
			uploadPath: arguments.args.upload,
			hasUpload: len(arguments.args.upload) > 0 && fileExists(arguments.args.upload)
		};
		if (result.hasUpload) {
			var bytes = fileReadBinary(arguments.args.upload);
			result.uploadSize = arrayLen(bytes);
			result.uploadMd5 = lCase(hash(bytes, "MD5"));
		}
		return rep(result);
	}

}
