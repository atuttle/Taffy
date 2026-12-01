component extends="testbox.system.BaseSpec" {

	function beforeAll() {
		var host = cgi.server_name;
		if (!len(host)) host = "localhost";
		variables.baseURL = "http://#host#:#cgi.server_port#/tests/testapi/index.cfm?endpoint=";
		variables.boundary = "----TaffyBoundary" & replace(createUUID(), "-", "", "all");
		variables.title = "Caf" & chr(233) & " " & chr(10003);

		// every byte value, plus CRLFs and dashes that look like the start of a delimiter
		var hex = "";
		for (var i = 0; i <= 255; i++) {
			hex &= right("0" & formatBaseN(i, 16), 2);
		}
		variables.fileBytes = binaryDecode(hex & "0D0A2D2D0D0A0D0A2D2D", "hex");
	}

	private array function uploadParts() {
		return [
			{name: "title", value: variables.title},
			{name: "upload", filename: "bytes.bin", value: variables.fileBytes}
		];
	}

	private struct function multipartRequest(required string method, required string uri, required array parts) {
		var crlf = chr(13) & chr(10);
		// ISO-8859-1 maps each byte to one character, so the file bytes can be spliced into the body
		var body = "";
		for (var part in arguments.parts) {
			body &= "--" & variables.boundary & crlf & 'Content-Disposition: form-data; name="' & part.name & '"';
			if (structKeyExists(part, "filename")) {
				body &= '; filename="' & part.filename & '"' & crlf & "Content-Type: application/octet-stream";
			}
			var bytes = isBinary(part.value) ? part.value : charsetDecode(part.value, "UTF-8");
			body &= crlf & crlf & charsetEncode(bytes, "ISO-8859-1") & crlf;
		}
		body &= "--" & variables.boundary & "--" & crlf;
		var result = {};

		cfhttp(url=variables.baseURL & arguments.uri, method=arguments.method, result="result", timeout=10, charset="utf-8") {
			cfhttpparam(type="header", name="Content-Type", value="multipart/form-data; boundary=" & variables.boundary);
			cfhttpparam(type="header", name="Accept", value="application/json");
			cfhttpparam(type="body", value=charsetDecode(body, "ISO-8859-1"));
		}

		var responseBody = result.fileContent;
		if (!isSimpleValue(responseBody)) {
			responseBody = toString(responseBody);
		}
		return {
			status_code: val(result.statusCode),
			data: deserializeJSON(trim(responseBody))
		};
	}

	function run() {

		describe("multipart/form-data uploads", function() {

			it("passes form fields and binary files to PUT", function() {
				var res = multipartRequest("PUT", "/upload/42", uploadParts());
				expect(res.status_code).toBe(200);
				expect(res.data.method).toBe("PUT");
				expect(res.data.id).toBe("42");
				expect(res.data.title).toBeWithCase(variables.title);
				expect(res.data.hasUpload).toBeTrue();
				expect(res.data.uploadSize).toBe(arrayLen(variables.fileBytes));
				expect(res.data.uploadMd5).toBe(lCase(hash(variables.fileBytes, "MD5")));
			});

			it("still passes form fields and binary files to POST", function() {
				var res = multipartRequest("POST", "/upload/42", uploadParts());
				expect(res.status_code).toBe(200);
				expect(res.data.method).toBe("POST");
				expect(res.data.title).toBeWithCase(variables.title);
				expect(res.data.hasUpload).toBeTrue();
				expect(res.data.uploadMd5).toBe(lCase(hash(variables.fileBytes, "MD5")));
			});

			it("ignores an empty file input that shares a name with a PUT upload", function() {
				var parts = uploadParts();
				arrayPrepend(parts, {name: "upload", filename: "", value: ""});
				var res = multipartRequest("PUT", "/upload/42", parts);
				expect(res.data.hasUpload).toBeTrue();
				expect(res.data.uploadMd5).toBe(lCase(hash(variables.fileBytes, "MD5")));
			});

			it("removes PUT upload temp files after the request", function() {
				var res = multipartRequest("PUT", "/upload/42", uploadParts());
				expect(res.data.hasUpload).toBeTrue();
				expect(fileExists(res.data.uploadPath)).toBeFalse();
			});

		});

	}

}
