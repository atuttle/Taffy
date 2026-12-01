<cfcomponent extends="taffy.core.resource" taffy:uri="/body/{id}">

	<cffunction name="post" output="false">
		<cfargument name="id" type="numeric" required="true" />
		<cfargument name="requiredString" type="string" required="true" />
		<cfargument name="requiredNumber" type="numeric" required="true" />
		<cfargument name="requiredBoolean" type="boolean" required="true" />
		<cfargument name="requiredStruct" type="struct" required="true" />
		<cfargument name="requiredArray" type="array" required="true" />
		<cfargument name="requiredAny" type="any" required="true" />
		<cfargument name="optionalString" type="string" />
		<cfargument name="optionalNumber" type="numeric" />
		<cfargument name="optionalBoolean" type="boolean" />
		<cfargument name="optionalStruct" type="struct" />
		<cfargument name="optionalArray" type="array" />
		<cfargument name="optionalAny" />
		<cfargument name="runtimeStruct" type="struct" default="#structNew()#" />
		<cfargument name="runtimeArray" type="array" default="#arrayNew(1)#" />
		<cfargument name="defaultMarkup" type="string" default="</script>" />
		<cfargument name="defaultString" type="string" default="Ada" />
		<cfargument name="defaultEmpty" type="string" default="" />
		<cfargument name="defaultNumber" type="numeric" default="42" />
		<cfargument name="defaultZero" type="numeric" default="0" />
		<cfargument name="defaultFalse" type="boolean" default="false" />
		<cfargument name="defaultTrue" type="boolean" default="true" />
		<cfargument name="injected" type="string" required="true" taffy_dashboard_hide="true" />
		<cfargument name="docsHidden" type="string" default="secret" taffy_docs_hide="true" />
		<cfargument name="colonDashboardHidden" type="string" default="secret" taffy:dashboard:hide="true" />
		<cfargument name="colonDocsHidden" type="string" default="secret" taffy:docs:hide="true" />
		<cfreturn rep({supplied: arguments, receivedArguments: request.receivedArguments, rawBody: toString(getHttpRequestData().content)}) />
	</cffunction>

	<cffunction name="put" output="false">
		<cfargument name="id" type="numeric" required="true" />
		<cfargument name="requiredString" type="string" required="true" />
		<cfargument name="requiredNumber" type="numeric" required="true" />
		<cfargument name="requiredBoolean" type="boolean" required="true" />
		<cfargument name="requiredStruct" type="struct" required="true" />
		<cfargument name="requiredArray" type="array" required="true" />
		<cfargument name="requiredAny" type="any" required="true" />
		<cfargument name="optionalString" type="string" />
		<cfargument name="optionalNumber" type="numeric" />
		<cfargument name="optionalBoolean" type="boolean" />
		<cfargument name="optionalStruct" type="struct" />
		<cfargument name="optionalArray" type="array" />
		<cfargument name="optionalAny" />
		<cfargument name="runtimeStruct" type="struct" default="#structNew()#" />
		<cfargument name="runtimeArray" type="array" default="#arrayNew(1)#" />
		<cfargument name="defaultMarkup" type="string" default="</script>" />
		<cfargument name="defaultString" type="string" default="Ada" />
		<cfargument name="defaultEmpty" type="string" default="" />
		<cfargument name="defaultNumber" type="numeric" default="42" />
		<cfargument name="defaultZero" type="numeric" default="0" />
		<cfargument name="defaultFalse" type="boolean" default="false" />
		<cfargument name="defaultTrue" type="boolean" default="true" />
		<cfargument name="injected" type="string" required="true" taffy_dashboard_hide="true" />
		<cfargument name="docsHidden" type="string" default="secret" taffy_docs_hide="true" />
		<cfargument name="colonDashboardHidden" type="string" default="secret" taffy:dashboard:hide="true" />
		<cfargument name="colonDocsHidden" type="string" default="secret" taffy:docs:hide="true" />
		<cfreturn rep({supplied: arguments, receivedArguments: request.receivedArguments, rawBody: toString(getHttpRequestData().content)}) />
	</cffunction>

	<cffunction name="patch" output="false">
		<cfargument name="id" type="numeric" required="true" />
		<cfargument name="requiredString" type="string" required="true" />
		<cfargument name="requiredNumber" type="numeric" required="true" />
		<cfargument name="requiredBoolean" type="boolean" required="true" />
		<cfargument name="requiredStruct" type="struct" required="true" />
		<cfargument name="requiredArray" type="array" required="true" />
		<cfargument name="requiredAny" type="any" required="true" />
		<cfargument name="optionalString" type="string" />
		<cfargument name="optionalNumber" type="numeric" />
		<cfargument name="optionalBoolean" type="boolean" />
		<cfargument name="optionalStruct" type="struct" />
		<cfargument name="optionalArray" type="array" />
		<cfargument name="optionalAny" />
		<cfargument name="runtimeStruct" type="struct" default="#structNew()#" />
		<cfargument name="runtimeArray" type="array" default="#arrayNew(1)#" />
		<cfargument name="defaultMarkup" type="string" default="</script>" />
		<cfargument name="defaultString" type="string" default="Ada" />
		<cfargument name="defaultEmpty" type="string" default="" />
		<cfargument name="defaultNumber" type="numeric" default="42" />
		<cfargument name="defaultZero" type="numeric" default="0" />
		<cfargument name="defaultFalse" type="boolean" default="false" />
		<cfargument name="defaultTrue" type="boolean" default="true" />
		<cfargument name="injected" type="string" required="true" taffy_dashboard_hide="true" />
		<cfargument name="docsHidden" type="string" default="secret" taffy_docs_hide="true" />
		<cfargument name="colonDashboardHidden" type="string" default="secret" taffy:dashboard:hide="true" />
		<cfargument name="colonDocsHidden" type="string" default="secret" taffy:docs:hide="true" />
		<cfreturn rep({supplied: arguments, receivedArguments: request.receivedArguments, rawBody: toString(getHttpRequestData().content)}) />
	</cffunction>

</cfcomponent>
