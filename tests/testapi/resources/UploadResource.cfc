component extends="taffy.core.resource" taffy:uri="/upload/{id}" taffy_dashboard_hide="true" taffy_docs_hide="true" output="false" {

	function post(required string id, string title = "", string upload = "") output="false" {
		return rep(describeUpload("POST", arguments));
	}

	function put(required string id, string title = "", string upload = "") output="false" {
		return rep(describeUpload("PUT", arguments));
	}

	private struct function describeUpload(required string method, required struct args) output="false" {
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
		return result;
	}

}
