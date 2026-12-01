component output="false" {

	public string function getGroup(required struct metadata, required string uri) {
		for (var key in ["taffy:docs:group", "taffy_docs_group"]) {
			if (structKeyExists(arguments.metadata, key) && len(trim(arguments.metadata[key]))) {
				return trim(arguments.metadata[key]);
			}
		}
		var segment = listFirst(arguments.uri, "/");
		return len(segment) ? segment : "/";
	}

	public struct function getTaffyMetadata(required struct metadata)
		hint="The taffy:/taffy_ keys declared on a resource. metadata: component keys, parents first so the resource's own value wins. methods: each function the resource declares, by name." {
		var result = { "metadata": getComponentTaffyKeys(arguments.metadata), "methods": {} };
		if (structKeyExists(arguments.metadata, "functions") && isArray(arguments.metadata.functions)) {
			for (var func in arguments.metadata.functions) {
				result.methods[func.name] = getTaffyKeys(func);
			}
		}
		return result;
	}

	public struct function mergeTaffyMetadata(required struct taffyMetadata, string method = "")
		hint="A copy of the component keys, overridden by the named method's keys. An unknown or blank method adds nothing." {
		var result = duplicate(arguments.taffyMetadata.metadata);
		if (structKeyExists(arguments.taffyMetadata.methods, arguments.method)) {
			structAppend(result, duplicate(arguments.taffyMetadata.methods[arguments.method]), true);
		}
		return result;
	}

	public string function normalizeTaffyKey(required string key)
		hint="taffy_ext_role and taffy:ext:role name the same key; both become taffy:ext:role." {
		var result = lcase(trim(arguments.key));
		if (left(result, 6) == "taffy_") {
			result = replace(result, "_", ":", "all");
		}
		return result;
	}

	private struct function getComponentTaffyKeys(required struct metadata) {
		var result = {};
		if (structKeyExists(arguments.metadata, "extends") && isStruct(arguments.metadata.extends)) {
			result = getComponentTaffyKeys(arguments.metadata.extends);
		}
		structAppend(result, getTaffyKeys(arguments.metadata), true);
		return result;
	}

	private struct function getTaffyKeys(required struct metadata)
		hint="When one element sets both forms of a key, the colon form wins, as with taffy:docs:group." {
		var result = {};
		for (var prefix in ["taffy_", "taffy:"]) {
			for (var key in arguments.metadata) {
				if (left(key, 6) == prefix) {
					result[normalizeTaffyKey(key)] = arguments.metadata[key];
				}
			}
		}
		return result;
	}

	// The URI can't match without its tokens, so their arguments are required even when the method doesn't say so.
	public boolean function isRequiredParam(required struct param, required array tokens) {
		return arrayFindNoCase(arguments.tokens, arguments.param.name) > 0
			|| (structKeyExists(arguments.param, "required") && arguments.param.required);
	}

}
