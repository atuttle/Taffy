<cfcomponent extends="taffy.core.resource" taffy:uri="/inbox" taffy:docs:group='Messaging & "Mail"' taffy:docs:name="Your inbox" output="false">
	<cffunction name="get" output="false">
		<cfreturn rep({message: "inbox"}) />
	</cffunction>
</cfcomponent>
