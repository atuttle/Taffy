<cfcomponent extends="taffy.core.resource" taffy:uri="/invalid-defaults">
	<cffunction name="post" output="false">
		<cfargument name="number" type="numeric" default="" />
		<cfargument name="flag" type="boolean" default="" />
		<cfreturn noData() />
	</cffunction>
</cfcomponent>
