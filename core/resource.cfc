component hint="base class for taffy REST components" {

	public function forceString(required data) hint="the data that is being forced to serialize as a string" {
		return chr(2) & arguments.data;
	}

	variables.encode = {};
	variables.encode.string = forceString;

	public function representationOf(required data) output="false" hint="returns an object capable of serializing the data in a variety of formats" {
		return getRepInstance().setData(arguments.data);
	}

	public function rep(required data) output="false" hint="alias for representationOf" {
		return representationOf(arguments.data);
	}

	private function noData() output="false" hint="use this function to return only headers to the consumer, no data" {
		return getRepInstance().noData();
	}

	private function noContent() output="false" hint="use this function to return only headers to the consumer, no data" {
		return getRepInstance().noContent();
	}

	private function streamFile(required fileName) output="false" hint="Use this function to specify a file name (eg c:\tmp\kitten.jpg) to be streamed to the client. When you use this method it is *required* that you also use .withMime() to specify the mime type." {
		return getRepInstance().setFileName(arguments.fileName);
	}

	private function streamBinary(required binaryData) output="false" hint="Use this function to stream binary data, like a generated PDF object, to the client. When you use this method it is *required* that you also use .withMime() to specify the mime type." {
		return getRepInstance().setFileData(arguments.binaryData);
	}

	private function streamImage(required binaryData) output="false" hint="Use this function to stream binary data, like a generated PDF object, to the client. When you use this method it is *required* that you also use .withMime() to specify the mime type." {
		return getRepInstance().setImageData(arguments.binaryData);
	}

	public function saveLog(exception) {
		var logger = createObject("component", application._taffy.settings.exceptionLogAdapter).init(
			application._taffy.settings.exceptionLogAdapterConfig
		);
		logger.saveLog(exception);
	}

	private array function qToArray(required query q, cb) output="false" {
		var local = {};
		if (structKeyExists(server, "lucee")) {
			local.Columns = listToArray(arguments.q.getColumnList(false));
		} else {
			local.Columns = arguments.q.getMetaData().getColumnLabels();
		}
		local.QueryArray = [];
		for (local.RowIndex = 1; local.RowIndex <= arguments.q.RecordCount; local.RowIndex++) {
			local.Row = {};
			local.numCols = arrayLen(local.Columns);
			for (local.ColumnIndex = 1; local.ColumnIndex <= local.numCols; local.ColumnIndex++) {
				local.ColumnName = local.Columns[local.ColumnIndex];
				if (local.ColumnName != "") {
					local.Row[local.ColumnName] = arguments.q[local.ColumnName][local.RowIndex];
				}
			}
			if (structKeyExists(arguments, "cb")) {
				local.Row = cb(local.Row);
			}
			arrayAppend(local.QueryArray, local.Row);
		}
		return local.QueryArray;
	}

	variables.funcs = getFunctionList();
	if (!structKeyExists(variables.funcs, "queryToArray")) {
		private array function queryToArray(required query q, cb) output="false" {
			return qToArray(arguments.q, arguments.cb);
		}
	}

	private struct function qToStruct(required query q, cb) output="false" {
		var local = {};

		if (q.recordcount gt 1) {
			throw(message="Unable to convert query resultset with more than one record to a simple struct, use queryToArray() instead");
		}

		if (structKeyExists(server, "lucee")) {
			local.Columns = listToArray(arguments.q.getColumnList(false));
		} else {
			local.Columns = arguments.q.getMetaData().getColumnLabels();
		}

		local.QueryStruct = {};
		local.numCols = arrayLen(local.Columns);

		for (local.ColumnIndex = 1; local.ColumnIndex <= local.numCols; local.ColumnIndex++) {
			local.ColumnName = local.Columns[local.ColumnIndex];
			if (local.ColumnName != "") {
				if (structKeyExists(arguments, "cb")) {
					local.QueryStruct[local.ColumnName] = cb(local.ColumnName, arguments.q[local.ColumnName][1]);
				} else {
					local.QueryStruct[local.ColumnName] = arguments.q[local.ColumnName][1];
				}
			}
		}

		return local.QueryStruct;
	}

	if (!structKeyExists(variables.funcs, "queryToStruct")) {
		private struct function queryToStruct(required query q, cb) output="false" {
			return qToStruct(arguments.q, arguments.cb);
		}
	}

	/**
	 * function that gets the representation class instance
	 * -- if the argument is blank, we use the default from taffy settings
	 * -- if the argument is a beanName, the bean is returned from the factory;
	 * -- otherwise it is assumed to be a cfc path and that cfc instance is returned
	 */
	private function getRepInstance(string repClass="") output="false" {
		var rep = "";
		if (repClass eq "") {
			// recursion not the most efficient path here, but it's damn readable
			return getRepInstance(application._taffy.settings.serializer);
		} else if (application._taffy.factory.containsBean(arguments.repClass)) {
			rep = application._taffy.factory.getBean(arguments.repClass);
		} else {
			rep = createObject("component", arguments.repClass);
		}
		rep.setNoDataSends204NoContent(application._taffy.settings.noDataSends204NoContent);
		return rep;
	}

	package function addDebugData(data) output="false" {
		request.debugData = arguments.data;
	}

	/**
	 * The taffy:/taffy_ keys declared on this resource, named in colon form (taffy_ext_role becomes taffy:ext:role).
	 * Without a method: the component's keys, including keys inherited from parent components.
	 * With a method name: the component's keys overridden by that method's keys; only the method's keys when merged is false.
	 * Returns a copy, so changing it doesn't affect later calls.
	 */
	public struct function getTaffyMetadata(string method = "", boolean merged = true) output="false" {
		if (!structKeyExists(variables, "_taffyMetadata")) {
			variables._taffyMetadataReader = createObject("component", "taffy.core.resourceMetadata");
			variables._taffyMetadata = variables._taffyMetadataReader.getTaffyMetadata(getMetaData(this));
		}
		if (!len(arguments.method)) {
			return duplicate(variables._taffyMetadata.metadata);
		}
		if (!arguments.merged) {
			return structKeyExists(variables._taffyMetadata.methods, arguments.method) ? duplicate(variables._taffyMetadata.methods[arguments.method]) : {};
		}
		return variables._taffyMetadataReader.mergeTaffyMetadata(variables._taffyMetadata, arguments.method);
	}

	/**
	 * One key from getTaffyMetadata(method), or defaultValue when neither the method nor the component sets it.
	 * The key may use either form: taffy:ext:role or taffy_ext_role.
	 */
	public any function getTaffyMetadataValue(required string method, required string key, any defaultValue = "") output="false" {
		var metadata = getTaffyMetadata(arguments.method);
		var normalizedKey = variables._taffyMetadataReader.normalizeTaffyKey(arguments.key);
		return structKeyExists(metadata, normalizedKey) ? metadata[normalizedKey] : arguments.defaultValue;
	}

}
