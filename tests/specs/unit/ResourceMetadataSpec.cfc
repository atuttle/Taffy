component extends="testbox.system.BaseSpec" {

	function run() {
		describe("resource documentation groups", function() {
			var metadata = new core.resourceMetadata();

			it("groups collection and member URIs by their first segment", function() {
				expect(metadata.getGroup({}, "/messages")).toBe("messages");
				expect(metadata.getGroup({}, "/messages/{id}")).toBe("messages");
				expect(metadata.getGroup({}, "/")).toBe("/");
			});

			it("lets unrelated and versioned URIs share an explicit group", function() {
				expect(metadata.getGroup({"taffy:docs:group": "Messaging"}, "/inbox")).toBe("Messaging");
				expect(metadata.getGroup({taffy_docs_group: "Messaging"}, "/v1/messages")).toBe("Messaging");
			});

			it("prefers a nonblank colon annotation and ignores blank overrides", function() {
				expect(metadata.getGroup({"taffy:docs:group": " Mail ", taffy_docs_group: "Other"}, "/messages")).toBe("Mail");
				expect(metadata.getGroup({"taffy:docs:group": " ", taffy_docs_group: "Mail"}, "/messages")).toBe("Mail");
				expect(metadata.getGroup({taffy_docs_group: " "}, "/messages")).toBe("messages");
			});
		});
	}

}
